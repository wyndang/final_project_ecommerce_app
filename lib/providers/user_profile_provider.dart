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
    // Khởi tạo ban đầu nếu user đã đăng nhập
    if (_authProvider.isLoggedIn && _authProvider.currentUser != null) {
      _initializeUserData(_authProvider.currentUser!.$id);
    }
  }

  void _handleAuthChange() {
    if (_authProvider.isLoggedIn && _authProvider.currentUser != null) {
      _initializeUserData(_authProvider.currentUser!.$id);
    } else {
      // User đã đăng xuất, xóa dữ liệu
      clearUserDataInternal();
    }
  }

  Future<void> _initializeUserData(String userId) async {
    _errorOccurredLoadingProfile = false; // Reset lỗi trước khi load
    await loadUserProfile(userId); // loadUserProfile sẽ set _isLoadingProfile
    // Chỉ load address nếu profile được load thành công và userProfile không null
    if (!_errorOccurredLoadingProfile && _userProfile != null) {
      await loadAddresses(userId); // loadAddresses sẽ set _isLoadingAddresses
    }
  }

  // Hàm nội bộ để reset state, không cần notify ở đây vì các hàm gọi nó sẽ notify
  void clearUserDataInternal() {
    _userProfile = null;
    _addresses = [];
    _isLoadingProfile = false;
    _isLoadingAddresses = false;
    _isUploadingAvatar = false;
    _error = null;
    _errorOccurredLoadingProfile = false;
    // Không notifyListeners() ở đây, để hàm gọi quyết định
  }

  // Hàm public để UI có thể gọi (ví dụ khi logout)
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
    if (!_authProvider.isLoggedIn) return; // Chỉ load nếu đã đăng nhập
    _isLoadingProfile = true;
    _error = null;
    _errorOccurredLoadingProfile = false; // Reset lỗi
    notifyListeners();
    try {
      _userProfile = await _appwriteService.getUserProfile(userId);
      if (_userProfile == null && _authProvider.currentUser != null) {
        // Nếu profile không tồn tại, thử tạo mới
        developer.log("Profile chưa tồn tại cho user $userId. Đang tạo mới...", name: 'UserProfileProvider');
        _userProfile = await _appwriteService.createUserProfile(
          userId: _authProvider.currentUser!.$id,
          fullName: _authProvider.currentUser!.name.isNotEmpty ? _authProvider.currentUser!.name : "Người dùng mới",
          // Các trường khác có thể để null hoặc giá trị mặc định
          address: "", // Hoặc null nếu AppwriteService cho phép
          loyaltyPoints: 0,
        );
        if (_userProfile == null) {
          _error = "Không thể tạo hồ sơ người dùng.";
          _errorOccurredLoadingProfile = true; // Set lỗi nếu tạo không thành công
        }
      }
    } catch (e) {
      _error = "Không thể tải hồ sơ: ${e.toString()}";
      _errorOccurredLoadingProfile = true; // Set lỗi
      developer.log("UserProfileProvider loadUserProfile Error: $e", name: 'UserProfileProvider.Error');
    }
    _isLoadingProfile = false;
    notifyListeners();
  }

  Future<bool> updateProfileData({
    String? accountName,
    String? profileFullName,
    String? address,
    String? phone,
    int? loyaltyPoints,
  }) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    final userId = _authProvider.currentUser!.$id;
    _error = null;

    try {
      bool accountNameChanged = false;
      if (accountName != null && accountName != _authProvider.currentUser!.name) {
        await _appwriteService.updateUserNameOnAccount(accountName);
        accountNameChanged = true;
      }

      AppwriteUserProfile? profileToUpdate = _userProfile;
      if (profileToUpdate == null) {
        developer.log("Profile không tồn tại, đang thử tạo mới trước khi cập nhật...", name: 'UserProfileProvider');
        profileToUpdate = await _appwriteService.createUserProfile(
            userId: userId,
            fullName: profileFullName ?? accountName ?? _authProvider.currentUser!.name,
            address: address ?? "",
            phone: phone,
            loyaltyPoints: loyaltyPoints ?? 0);
        if (profileToUpdate == null) {
          throw Exception("Không thể tạo hồ sơ người dùng mới để cập nhật.");
        }
        _userProfile = profileToUpdate;
      }

      final updatedProfile = await _appwriteService.updateUserProfile(
        profileDocumentId: profileToUpdate.id,
        fullName: profileFullName ?? profileToUpdate.fullName,
        address: address,
        phone: phone,
        loyaltyPoints: loyaltyPoints ?? profileToUpdate.loyaltyPoints,
      );

      _userProfile = updatedProfile;

      if (accountNameChanged) {
        await _authProvider.refreshCurrentUser();
      }

      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi cập nhật hồ sơ: ${e.toString()}";
      developer.log("UserProfileProvider updateProfileData Error: $e", name: 'UserProfileProvider.Error');
      notifyListeners();
      return false;
    }
  }

  Future<bool> useLoyaltyPoints(String userId, int pointsToUse) async {
    // Ensure userId matches current user for security, though Appwrite rules should handle this.
    if (_userProfile == null || _userProfile!.userId != userId || _userProfile!.loyaltyPoints < pointsToUse) {
      _error = "Không đủ điểm thưởng hoặc profile không hợp lệ.";
      notifyListeners();
      return false;
    }
    final newPoints = _userProfile!.loyaltyPoints - pointsToUse;
    return await updateProfileData(loyaltyPoints: newPoints);
  }

  Future<bool> uploadAndSetAvatar(XFile imageFile) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    final userId = _authProvider.currentUser!.$id;

    AppwriteUserProfile? profileForAvatar = _userProfile;
    // Đảm bảo profile tồn tại cho user hiện tại
    if (profileForAvatar == null || profileForAvatar.userId != userId) {
      developer.log("Profile không tồn tại hoặc không khớp cho user $userId để gán avatar, đang tạo/load lại...", name: 'UserProfileProvider');
      await loadUserProfile(userId); // Thử load lại, hàm này sẽ tạo nếu chưa có
      profileForAvatar = _userProfile; // Gán lại giá trị _userProfile sau khi load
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

      // Cập nhật avatarUrl trong UserProfile document
      final updatedProfile = await _appwriteService.updateUserProfile(
        profileDocumentId: profileForAvatar.id, // Phải là id của document profile
        avatarUrl: viewUrl,
      );

      _userProfile = updatedProfile; // Cập nhật profile trong state
      _isUploadingAvatar = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi tải lên ảnh đại diện: ${e.toString()}";
      developer.log("UserProfileProvider uploadAndSetAvatar Error: $_error", name: 'UserProfileProvider.Error');
      _isUploadingAvatar = false;
      notifyListeners();
      return false;
    }
  }


  Future<void> loadAddresses(String userId) async {
    if (!_authProvider.isLoggedIn) return;
    _isLoadingAddresses = true;
    _error = null;
    notifyListeners();
    try {
      _addresses = await _appwriteService.getUserAddresses(userId);
    } catch (e) {
      _error = "Không thể tải danh sách địa chỉ: $e";
      developer.log("UserProfileProvider loadAddresses Error: $e", name: 'UserProfileProvider.Error');
      _addresses = [];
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
        userId: _authProvider.currentUser!.$id,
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
        await loadAddresses(_authProvider.currentUser!.$id);
        // Nếu địa chỉ mới là mặc định, đảm bảo UserProfile được cập nhật (AppwriteService đã làm)
        // và UI được cập nhật thông qua notifyListeners của loadAddresses.
      }
      _isLoadingAddresses = false;
      notifyListeners(); // LoadAddresses đã notify rồi, nhưng để chắc chắn
      return newAddress != null;
    } catch (e) {
      _error = "Lỗi thêm địa chỉ: ${e.toString()}";
      _isLoadingAddresses = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateAddress(AppwriteAddress addressData) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    _isLoadingAddresses = true;
    _error = null;
    notifyListeners();
    try {
      final updatedAddress = await _appwriteService.updateAddress(
        addressDocumentId: addressData.id,
        userId: _authProvider.currentUser!.$id, // Quan trọng: truyền userId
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
        // Tương tự như addAddress, AppwriteService đã xử lý cập nhật profile nếu cần
      }
      _isLoadingAddresses = false;
      notifyListeners();
      return updatedAddress != null;
    } catch (e) {
      _error = "Lỗi cập nhật địa chỉ: ${e.toString()}";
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
      await _appwriteService.deleteAddress(addressId, _authProvider.currentUser!.$id);
      await loadAddresses(_authProvider.currentUser!.$id);
      // AppwriteService đã xử lý cập nhật profile nếu địa chỉ bị xóa là default
      _isLoadingAddresses = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi xóa địa chỉ: ${e.toString()}";
      _isLoadingAddresses = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> setAddressAsDefault(String addressId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return false;
    _isLoadingAddresses = true;
    _error = null;
    notifyListeners();
    try {
      await _appwriteService.setDefaultAddress(_authProvider.currentUser!.$id, addressId);
      await loadAddresses(_authProvider.currentUser!.$id);
      // AppwriteService đã xử lý cập nhật profile
      _isLoadingAddresses = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi đặt địa chỉ mặc định: ${e.toString()}";
      _isLoadingAddresses = false;
      notifyListeners();
      return false;
    }
  }


  Future<bool> changePassword(String oldPassword, String newPassword) async {
    if (!_authProvider.isLoggedIn) return false;
    _error = null;
    // Không set _isLoadingProfile = true vì đây là hành động riêng biệt
    notifyListeners();
    try {
      await _appwriteService.updateUserPassword(oldPassword: oldPassword, newPassword: newPassword);
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi đổi mật khẩu: ${e.toString()}";
      notifyListeners();
      return false;
    }
  }


  Future<bool> requestPasswordRecovery(String email) async {
    // Hàm này có thể được gọi ngay cả khi chưa đăng nhập
    String recoveryUrl;
    if (kIsWeb) {
      // Đảm bảo tên route là chính xác và có '#' ở đầu cho web
      recoveryUrl = Uri.base.resolve('#${AuthScreen.ResetPasswordScreen.routeName}').toString();
      developer.log("UserProfileProvider: Web password recovery URL: $recoveryUrl", name: "UserProfileProvider.Info");
    } else {
      // Đảm bảo scheme này được khai báo trong AndroidManifest.xml và Info.plist
      recoveryUrl = 'appwrite-callback-finalproject://reset-password'; // Hoặc scheme bạn đã định nghĩa
    }

    _isLoadingProfile = true; // Có thể dùng chung isLoadingProfile hoặc tạo biến riêng
    _error = null;
    notifyListeners();
    try {
      await _appwriteService.createPasswordRecovery(email, recoveryUrl);
      _isLoadingProfile = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = "Lỗi gửi yêu cầu khôi phục mật khẩu: ${e.toString()}";
      _isLoadingProfile = false;
      notifyListeners();
      return false;
    }
  }


  void showForgotPasswordDialog(BuildContext dialogContext, String? initialEmail) {
    final recoveryEmailControllerDialog = TextEditingController(text: initialEmail ?? '');
    final theme = Theme.of(dialogContext); // Lấy theme từ dialogContext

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
                  // Hiển thị loading indicator nếu muốn
                  // setState(() => _isLoadingProfile = true); // Nếu muốn có loading indicator
                  bool success = await requestPasswordRecovery(recoveryEmailControllerDialog.text.trim());
                  // if (mounted) setState(() => _isLoadingProfile = false); // Tắt loading

                  Navigator.of(ctx).pop(); // Đóng dialog trước khi hiển thị SnackBar

                  // Kiểm tra mounted của dialogContext trước khi hiển thị SnackBar
                  // (Thực ra nên kiểm tra mounted của State chứa dialogContext)
                  // Một cách an toàn hơn là truyền ScaffoldMessengerState vào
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