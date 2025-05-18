// final_project/lib/features/admin/providers/admin_user_management_provider.dart
import 'package:flutter/material.dart';
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/services/appwrite_service.dart';
import 'dart:developer' as developer;

class AdminUserManagementProvider with ChangeNotifier {
  final AppwriteService _appwriteService;

  AdminUserManagementProvider(this._appwriteService);

  List<aw_models.User> _users = [];
  List<aw_models.User> get users => _users;

  int _totalUsers = 0;
  int get totalUsersCount => _totalUsers;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  int _currentPage = 0;
  final int _usersPerPage = 20; // Số lượng user mỗi lần fetch

  bool get hasMoreUsers => _users.length < _totalUsers;

  Future<void> fetchUsers({
    String? searchQuery,
    bool refresh = false,
  }) async {
    if (refresh) {
      _currentPage = 0;
      _users = [];
      _totalUsers = 0;
    }

    if (_isLoading && !refresh) return;
    if (!hasMoreUsers && !refresh && _users.isNotEmpty && searchQuery == null) return; // Chỉ dừng nếu không có search và đã hết

    _isLoading = true;
    _error = null;
    if (_currentPage == 0 || refresh) { // Chỉ notify loading toàn trang nếu là lần đầu hoặc refresh
      notifyListeners();
    }

    try {
      final offset = _currentPage * _usersPerPage;
      final Map<String, dynamic> result = await _appwriteService.adminListUsers(
        offset: offset,
        limit: _usersPerPage,
        searchQuery: searchQuery,
      );

      final List<dynamic> usersListRaw = result['users'] as List<dynamic>;
      final List<aw_models.User> fetchedUsers = usersListRaw
          .map((userData) => aw_models.User.fromMap(userData as Map<String, dynamic>))
          .toList();
      final int totalFetched = result['total'] as int;

      if (refresh) {
        _users = fetchedUsers;
      } else {
        // Tránh thêm trùng lặp nếu có
        final existingUserIds = _users.map((u) => u.$id).toSet();
        _users.addAll(fetchedUsers.where((u) => !existingUserIds.contains(u.$id)));
      }
      _totalUsers = totalFetched;
      if (fetchedUsers.isNotEmpty || refresh) {
        _currentPage++;
      }

    } catch (e) {
      _error = e.toString();
      developer.log('Lỗi khi tải danh sách người dùng (admin): $_error', name: 'AdminUserManagementProvider');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleUserStatus(String userId, bool currentStatus) async {
    return await updateUserStatus(userId, !currentStatus);
  }

  Future<bool> updateUserStatus(String userId, bool newStatus) async {
    _error = null; // Clear previous error
    // Không set isLoading ở đây vì đây là action trên từng item, không phải load cả list
    // notifyListeners(); // Có thể không cần notify ngay
    try {
      final success = await _appwriteService.adminUpdateUserStatus(userId, newStatus);
      if (success) {
        final userIndex = _users.indexWhere((user) => user.$id == userId);
        if (userIndex != -1) {
          // Tạo một User object mới với status đã cập nhật
          // Điều này quan trọng vì aw_models.User là immutable
          final oldUser = _users[userIndex];
          _users[userIndex] = aw_models.User(
            $id: oldUser.$id,
            $createdAt: oldUser.$createdAt,
            $updatedAt: DateTime.now().toIso8601String(), // Cập nhật thời gian
            name: oldUser.name,
            registration: oldUser.registration,
            status: newStatus, // << Status mới
            labels: oldUser.labels,
            passwordUpdate: oldUser.passwordUpdate,
            email: oldUser.email,
            phone: oldUser.phone,
            emailVerification: oldUser.emailVerification,
            phoneVerification: oldUser.phoneVerification,
            prefs: oldUser.prefs,
            accessedAt: oldUser.accessedAt,
            mfa: oldUser.mfa,
            targets: oldUser.targets,
          );
          notifyListeners();
        }
      } else {
        _error = "Không thể cập nhật trạng thái người dùng.";
        notifyListeners();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      developer.log('Lỗi khi cập nhật trạng thái người dùng (admin): $_error', name: 'AdminUserManagementProvider');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateUserDetailsByAdmin({
    required String userId,
    String? newName,
    String? newEmail,
    // bool? newEmailVerification, // Việc verify email thường do user tự làm
    String? newPhone,
    // bool? newPhoneVerification, // Tương tự
    Map<String, dynamic>? newPrefs,
    List<String>? newLabels,
  }) async {
    _error = null;
    try {
      final success = await _appwriteService.adminUpdateUserInfo(
        userId: userId,
        newName: newName,
        newEmail: newEmail,
        // newEmailVerification: newEmailVerification, // Bỏ qua nếu Appwrite function không xử lý
        newPhone: newPhone,
        // newPhoneVerification: newPhoneVerification, // Bỏ qua
        newPrefs: newPrefs,
        newLabels: newLabels,
      );

      if (success) {
        final userIndex = _users.indexWhere((user) => user.$id == userId);
        if (userIndex != -1) {
          final oldUser = _users[userIndex];
          _users[userIndex] = aw_models.User(
            $id: oldUser.$id,
            $createdAt: oldUser.$createdAt,
            $updatedAt: DateTime.now().toIso8601String(),
            name: newName ?? oldUser.name,
            registration: oldUser.registration,
            status: oldUser.status,
            labels: newLabels ?? oldUser.labels,
            passwordUpdate: oldUser.passwordUpdate,
            email: newEmail ?? oldUser.email,
            phone: newPhone ?? oldUser.phone,
            emailVerification: oldUser.emailVerification, // Giữ nguyên nếu không có logic cập nhật từ admin
            phoneVerification: oldUser.phoneVerification, // Giữ nguyên
            prefs: newPrefs != null ? aw_models.Preferences(data: newPrefs) : oldUser.prefs,
            accessedAt: oldUser.accessedAt,
            mfa: oldUser.mfa,
            targets: oldUser.targets,
          );
          notifyListeners();
        }
      } else {
        _error = "Không thể cập nhật thông tin người dùng.";
        notifyListeners();
      }
      return success;
    } catch (e) {
      _error = e.toString();
      developer.log('Lỗi khi cập nhật thông tin người dùng (admin): $_error', name: 'AdminUserManagementProvider');
      notifyListeners();
      return false;
    }
  }
}