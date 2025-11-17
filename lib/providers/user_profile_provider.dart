// final_project/lib/providers/user_profile_provider.dart
import 'package:flutter/material.dart';
import 'package:final_project/features/auth/screens/reset_password_screen.dart' as AuthScreen;
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_user_profile.dart';
import 'package:final_project/models/appwrite_address.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:developer' as developer;

class UserProfileProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  final AuthProvider _authProvider;

  AppwriteUserProfile? _userProfile;
  List<AppwriteAddress> _addresses = [];
  bool _isLoadingProfile = false;
  bool _isLoadingAddresses = false;
  bool _isUploadingAvatar = false;
  String? _error;
  bool _errorOccurredLoadingProfile = false;

  AppwriteUserProfile? get userProfile => _userProfile;
  List<AppwriteAddress> get addresses => [..._addresses];
  bool get isLoadingProfile => _isLoadingProfile;
  bool get isLoadingAddresses => _isLoadingAddresses;
  bool get isUploadingAvatar => _isUploadingAvatar;
  String? get error => _error;
  bool get errorOccurredLoadingProfilePublic => _errorOccurredLoadingProfile;

  UserProfileProvider({
    required AppwriteService appwriteService,
    required AuthProvider authProvider,
  })  : _appwriteService = appwriteService,
        _authProvider = authProvider {
    _authProvider.addListener(_handleAuthChange);
    if (_authProvider.isLoggedIn && _authProvider.currentUser != null) {
      _initializeUserData(_authProvider.currentUser!.$id);
    }
  }

  void _handleAuthChange() {
    if (_authProvider.isLoggedIn && _authProvider.currentUser != null) {
      _initializeUserData(_authProvider.currentUser!.$id);
    } else {
      clearUserDataInternal();
      notifyListeners(); // Thông báo cho UI biết đã clear
    }
  }

  Future<void> _initializeUserData(String userId) async {
    _errorOccurredLoadingProfile = false;
    await loadUserProfile(userId);
    if (!_errorOccurredLoadingProfile && _userProfile != null) {
      await loadAddresses(userId);
    }
  }

  void clearUserDataInternal() {
    _userProfile = null;
    _addresses = [];
    _isLoadingProfile = false;
    _isLoadingAddresses = false;
    _isUploadingAvatar = false;
    _error = null;
    _errorOccurredLoadingProfile = false;
  }

  void clearAllUserDataAndNotify() {
    clearUserDataInternal();
    notifyListeners();
  }


  @override
  void dispose() {
    _authProvider.removeListener(_handleAuthChange);
    super.dispose();
  }

  Future<void> loadUserProfile(String userId) async {
    // Đảm bảo người dùng hiện tại khớp với userId được yêu cầu, hoặc đây là admin đang load (cần logic admin riêng nếu có)
    if (!_authProvider.isLoggedIn || (_authProvider.currentUser?.$id != userId && !_authProvider.isAdmin)) {
      developer.log("loadUserProfile: User not logged in, ID mismatch, or not admin. Current: ${_authProvider.currentUser?.$id}, Requested: $userId. Clearing profile.", name: "UserProfileProvider.AuthError");
      clearUserDataInternal();
      notifyListeners();
      return;
    }

    _isLoadingProfile = true;
    _error = null;
    _errorOccurredLoadingProfile = false;
    // Không clear _userProfile ở đây để tránh UI nhấp nháy nếu load nhanh
    notifyListeners();

    try {
      AppwriteUserProfile? fetchedProfile = await _appwriteService.getUserProfile(userId);
      if (fetchedProfile != null) {
        _userProfile = fetchedProfile;
        developer.log("Hồ sơ user $userId đã được tải: ${_userProfile!.fullName}", name: 'UserProfileProvider.Info');
      } else {
        // Nếu profile là null và người dùng hiện tại chính là userId đó (không phải admin đang xem)
        // và chúng ta đang ở trong ngữ cảnh ngay sau khi đăng ký (userProfile của provider đang null)
        // thì mới nên thử tạo.
        if (_authProvider.currentUser!.$id == userId && _userProfile == null) {
          developer.log("Không tìm thấy hồ sơ cho user $userId. Thử tạo mới...", name: 'UserProfileProvider.Info');
          // Lấy tên từ AuthProvider nếu có, nếu không dùng placeholder
          String initialFullName = _authProvider.currentUser!.name.isNotEmpty
              ? _authProvider.currentUser!.name
              : "Người dùng mới";

          _userProfile = await _appwriteService.createUserProfile(
            userId: userId,
            fullName: initialFullName,
            loyaltyPoints: 0, // Mặc định
          );
          if (_userProfile == null) {
            _error = "Không thể tự động tạo hồ sơ người dùng.";
            _errorOccurredLoadingProfile = true;
            developer.log("Tạo hồ sơ tự động thất bại cho user $userId", name: 'UserProfileProvider.Error');
          } else {
            developer.log("Đã tự động tạo hồ sơ mới cho user $userId.", name: 'UserProfileProvider.Info');
          }
        } else {
          // Nếu không phải trường hợp trên (ví dụ: admin xem user không có profile, hoặc user đã có profile nhưng bị xóa)
          // thì chỉ ghi log, không tự tạo.
          developer.log("Không tìm thấy hồ sơ cho user $userId và không đủ điều kiện tự động tạo.", name: 'UserProfileProvider.Warning');
          _userProfile = null; // Đảm bảo _userProfile là null
        }
      }
    } catch (e) {
      _error = "Không thể tải hồ sơ: ${e.toString().replaceFirst("Exception: ", "")}";
      _errorOccurredLoadingProfile = true;
      _userProfile = null;
      developer.log("UserProfileProvider loadUserProfile Error: $e", name: 'UserProfileProvider.Error');
    }
    _isLoadingProfile = false;
    notifyListeners();
  }


  Future<bool> updateProfileData({
    String? accountName, // Tên trên Appwrite Account (currentUser.name)
    String? profileFullName, // Tên trong UserProfile document
    String? address, // Địa chỉ chính trong UserProfile document
    String? phone,
    int? loyaltyPoints,
  }) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    final userId = _authProvider.currentUser!.$id;
    _error = null;
    // _isLoadingProfile = true; // Cân nhắc set loading cho từng hành động cụ thể hơn
    // notifyListeners();

    try {
      bool accountNameChanged = false;
      // Cập nhật tên trên Appwrite Account nếu được cung cấp và khác với tên hiện tại
      if (accountName != null && accountName.trim() != _authProvider.currentUser!.name) {
        await _appwriteService.updateUserNameOnAccount(accountName.trim());
        accountNameChanged = true;
      }

      AppwriteUserProfile? profileToUpdate = _userProfile;

      // Nếu chưa có profile, tạo mới trước khi cập nhật
      if (profileToUpdate == null) {
        developer.log("Profile không tồn tại cho user $userId, đang thử tạo mới trước khi cập nhật...", name: 'UserProfileProvider');
        profileToUpdate = await _appwriteService.createUserProfile(
            userId: userId,
            fullName: profileFullName?.trim() ?? accountName?.trim() ?? _authProvider.currentUser!.name,
            address: address?.trim(),
            phone: phone?.trim(),
            loyaltyPoints: loyaltyPoints ?? 0);

        if (profileToUpdate == null) {
          throw Exception("Không thể tạo hồ sơ người dùng mới để cập nhật.");
        }
        _userProfile = profileToUpdate; // Gán profile mới tạo vào state
      }

      // Tiến hành cập nhật UserProfile document
      // SỬA LỖI: Gọi đúng phương thức updateUserProfile từ AppwriteService
      final updatedProfile = await _appwriteService.updateUserProfile(
        profileDocumentId: profileToUpdate.id, // Phải là documentId của UserProfile
        fullName: profileFullName?.trim() ?? profileToUpdate.fullName, // Giữ lại giá trị cũ nếu không có giá trị mới
        address: address?.trim(), // API service sẽ xử lý việc có gửi null hay không
        phone: phone?.trim(),
        loyaltyPoints: loyaltyPoints ?? profileToUpdate.loyaltyPoints,
      );

      _userProfile = updatedProfile; // Cập nhật profile trong state

      // Nếu tên tài khoản đã thay đổi, refresh lại AuthProvider để cập nhật currentUser.name
      if (accountNameChanged) {
        await _authProvider.refreshCurrentUser();
      }

      // _isLoadingProfile = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi cập nhật hồ sơ: ${e.toString().replaceFirst("Exception: ", "")}";
      developer.log("UserProfileProvider updateProfileData Error: $e", name: 'UserProfileProvider.Error');
      // _isLoadingProfile = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> useLoyaltyPoints(String userId, int pointsToUse) async {
    if (_userProfile == null || _userProfile!.userId != userId || _userProfile!.loyaltyPoints < pointsToUse) {
      _error = "Không đủ điểm thưởng hoặc profile không hợp lệ.";
      notifyListeners();
      return false;
    }
    final newPoints = _userProfile!.loyaltyPoints - pointsToUse;
    // Chỉ cập nhật trường loyaltyPoints
    return await updateProfileData(loyaltyPoints: newPoints);
  }

  Future<bool> uploadAndSetAvatar(XFile imageFile) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    final userId = _authProvider.currentUser!.$id;

    AppwriteUserProfile? profileForAvatar = _userProfile;
    if (profileForAvatar == null || profileForAvatar.userId != userId) {
      developer.log("Profile không tồn tại hoặc không khớp cho user $userId để gán avatar, đang tạo/load lại...", name: 'UserProfileProvider');
      await loadUserProfile(userId);
      profileForAvatar = _userProfile;
      if (profileForAvatar == null) {
        _error = "Không thể tạo hoặc tải hồ sơ để lưu ảnh đại diện.";
        notifyListeners();
        return false;
      }
    }

    _isUploadingAvatar = true;
    _error = null;
    notifyListeners();

    try {
      final uploadedFile = await _appwriteService.uploadAvatar(imageFile);
      final viewUrl = _appwriteService.getAvatarViewUrl(uploadedFile.$id);

      final updatedProfile = await _appwriteService.updateUserProfile(
        profileDocumentId: profileForAvatar.id,
        avatarUrl: viewUrl,
      );

      _userProfile = updatedProfile;
      _isUploadingAvatar = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi tải lên ảnh đại diện: ${e.toString().replaceFirst("Exception: ", "")}";
      developer.log("UserProfileProvider uploadAndSetAvatar Error: $_error", name: 'UserProfileProvider.Error');
      _isUploadingAvatar = false;
      notifyListeners();
      return false;
    }
  }


  Future<void> loadAddresses(String userId) async {
    if (!_authProvider.isLoggedIn || (_authProvider.currentUser?.$id != userId && !_authProvider.isAdmin) ) return;
    _isLoadingAddresses = true;
    _error = null;
    notifyListeners();
    try {
      _addresses = await _appwriteService.getUserAddresses(userId);
    } catch (e) {
      _error = "Không thể tải danh sách địa chỉ: ${e.toString().replaceFirst("Exception: ", "")}";
      developer.log("UserProfileProvider loadAddresses Error: $e", name: 'UserProfileProvider.Error');
      _addresses = []; // Reset nếu lỗi
    }
    _isLoadingAddresses = false;
    notifyListeners();
  }

  Future<bool> addAddress(AppwriteAddress addressData) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    _isLoadingAddresses = true;
    _error = null;
    notifyListeners();
    try {
      final newAddress = await _appwriteService.addAddress(
        userId: _authProvider.currentUser!.$id, // Luôn dùng ID của user đang đăng nhập
        recipientName: addressData.recipientName,
        streetAddress: addressData.streetAddress,
        ward: addressData.ward,
        district: addressData.district,
        city: addressData.city,
        phone: addressData.phone,
        isDefault: addressData.isDefault,
        label: addressData.label,
      );
      if (newAddress != null) {
        await loadAddresses(_authProvider.currentUser!.$id); // Tải lại danh sách để cập nhật UI
      }
      _isLoadingAddresses = false;
      // loadAddresses đã notify rồi, nhưng để chắc chắn nếu có thay đổi ngay
      if(newAddress != null) notifyListeners();
      return newAddress != null;
    } catch (e) {
      _error = "Lỗi thêm địa chỉ: ${e.toString().replaceFirst("Exception: ", "")}";
      _isLoadingAddresses = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateAddress(AppwriteAddress addressData) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null || _authProvider.currentUser!.$id != addressData.userId) {
      _error = "Không có quyền cập nhật địa chỉ này.";
      notifyListeners();
      return false;
    }
    _isLoadingAddresses = true;
    _error = null;
    notifyListeners();
    try {
      final updatedAddress = await _appwriteService.updateAddress(
        addressDocumentId: addressData.id,
        userId: _authProvider.currentUser!.$id, // Luôn dùng ID của user đang đăng nhập
        recipientName: addressData.recipientName,
        streetAddress: addressData.streetAddress,
        ward: addressData.ward,
        district: addressData.district,
        city: addressData.city,
        phone: addressData.phone,
        isDefault: addressData.isDefault,
        label: addressData.label,
        explicitlySetLabelToNull: addressData.label == null || addressData.label!.isEmpty,
      );
      if (updatedAddress != null) {
        await loadAddresses(_authProvider.currentUser!.$id);
      }
      _isLoadingAddresses = false;
      if(updatedAddress != null) notifyListeners();
      return updatedAddress != null;
    } catch (e) {
      _error = "Lỗi cập nhật địa chỉ: ${e.toString().replaceFirst("Exception: ", "")}";
      _isLoadingAddresses = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAddress(String addressId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    _isLoadingAddresses = true;
    _error = null;
    notifyListeners();
    try {
      // Cần kiểm tra xem địa chỉ này có thuộc user hiện tại không trước khi xóa
      // (Appwrite rules nên xử lý việc này, nhưng client-side check cũng tốt)
      final addressToDelete = _addresses.firstWhere((addr) => addr.id == addressId, orElse: () => AppwriteAddress(id: '', userId: 'temp', recipientName: '', streetAddress: '', ward: '', district: '', city: '', phone: '', createdAt: DateTime.now(), updatedAt: DateTime.now()));
      if (addressToDelete.userId != _authProvider.currentUser!.$id) {
        throw Exception("Không có quyền xóa địa chỉ này.");
      }

      await _appwriteService.deleteAddress(addressId, _authProvider.currentUser!.$id);
      await loadAddresses(_authProvider.currentUser!.$id);
      _isLoadingAddresses = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi xóa địa chỉ: ${e.toString().replaceFirst("Exception: ", "")}";
      _isLoadingAddresses = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> setAddressAsDefault(String addressId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    // Cần kiểm tra xem địa chỉ này có thuộc user hiện tại không
    final addressToSet = _addresses.firstWhere((addr) => addr.id == addressId, orElse: () => AppwriteAddress(id: '', userId: 'temp', recipientName: '', streetAddress: '', ward: '', district: '', city: '', phone: '', createdAt: DateTime.now(), updatedAt: DateTime.now()));
    if (addressToSet.userId != _authProvider.currentUser!.$id) {
      _error = "Không có quyền đặt địa chỉ này làm mặc định.";
      notifyListeners();
      return false;
    }

    _isLoadingAddresses = true;
    _error = null;
    notifyListeners();
    try {
      await _appwriteService.setDefaultAddress(_authProvider.currentUser!.$id, addressId);
      await loadAddresses(_authProvider.currentUser!.$id); // Tải lại để cập nhật isDefault
      await loadUserProfile(_authProvider.currentUser!.$id); // Tải lại profile để cập nhật defaultShippingAddressId
      _isLoadingAddresses = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi đặt địa chỉ mặc định: ${e.toString().replaceFirst("Exception: ", "")}";
      _isLoadingAddresses = false;
      notifyListeners();
      return false;
    }
  }


  Future<bool> changePassword(String oldPassword, String newPassword) async {
    if (!_authProvider.isLoggedIn) return false;
    _error = null;
    // Không set _isLoadingProfile = true ở đây vì đây là hành động riêng biệt
    notifyListeners(); // Có thể notify để UI biết đang có hành động (nếu cần loading indicator riêng)
    try {
      await _appwriteService.updateUserPassword(oldPassword: oldPassword, newPassword: newPassword);
      // Không cần notify ở đây vì không có state nào trong provider này thay đổi trực tiếp
      return true;
    } catch (e) {
      _error = "Lỗi đổi mật khẩu: ${e.toString().replaceFirst("Exception: ", "")}";
      notifyListeners(); // Notify để UI hiển thị lỗi
      return false;
    }
  }


  Future<bool> requestPasswordRecovery(String email) async {
    String recoveryUrl;
    if (kIsWeb) {
      recoveryUrl = Uri.base.resolve('#${AuthScreen.ResetPasswordScreen.routeName}').toString();
      developer.log("UserProfileProvider: Web password recovery URL: $recoveryUrl", name: "UserProfileProvider.Info");
    } else {
      recoveryUrl = 'appwrite-callback-finalproject://reset-password';
    }

    // _isLoadingProfile = true; // Có thể dùng chung isLoadingProfile hoặc tạo biến riêng
    _error = null;
    notifyListeners();
    try {
      await _appwriteService.createPasswordRecovery(email, recoveryUrl);
      // _isLoadingProfile = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi gửi yêu cầu khôi phục mật khẩu: ${e.toString().replaceFirst("Exception: ", "")}";
      // _isLoadingProfile = false;
      notifyListeners();
      return false;
    }
  }


  void showForgotPasswordDialog(BuildContext dialogContext, String? initialEmail) {
    final recoveryEmailControllerDialog = TextEditingController(text: initialEmail ?? '');
    final theme = Theme.of(dialogContext);

    showDialog(
        context: dialogContext,
        builder: (ctx) => AlertDialog(
          title: const Text('Khôi phục mật khẩu'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Nhập email của bạn để nhận hướng dẫn khôi phục mật khẩu.'),
              const SizedBox(height: 16),
              TextField(
                controller: recoveryEmailControllerDialog,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Hủy')),
            ElevatedButton(
              onPressed: () async {
                if (recoveryEmailControllerDialog.text.isNotEmpty) {
                  bool success = await requestPasswordRecovery(recoveryEmailControllerDialog.text.trim());
                  // Đảm bảo dialogContext vẫn còn mounted trước khi sử dụng
                  if (!Navigator.of(ctx).mounted) return;
                  Navigator.of(ctx).pop();

                  if (ScaffoldMessenger.maybeOf(dialogContext)?.mounted ?? false) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(
                        content: Text(success ? 'Kiểm tra email để khôi phục mật khẩu.' : 'Gửi yêu cầu thất bại: ${error ?? "Lỗi không xác định"}'),
                        backgroundColor: success ? Colors.green : theme.colorScheme.error,
                      ),
                    );
                  }
                }
              },
              child: const Text('Gửi'),
            ),
          ],
        ));
  }
}