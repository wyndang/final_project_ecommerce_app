// final_project/lib/features/admin/providers/admin_user_management_provider.dart
import 'package:flutter/material.dart';
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/services/appwrite_service.dart';
import 'dart:developer' as developer;
import 'dart:convert';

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
  final int _usersPerPage = 20;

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
    if (!hasMoreUsers && !refresh && _users.isNotEmpty && searchQuery == null) return;

    _isLoading = true;
    _error = null;
    if (_currentPage == 0 || refresh) {
      notifyListeners();
    }

    try {
      final offset = _currentPage * _usersPerPage;
      final execution = await _appwriteService.callCloudFunction(
          AppwriteService.YOUR_CONSOLIDATED_FUNCTION_ID,
          'admin_listUsers',
          {
            'offset': offset,
            'limit': _usersPerPage,
            if (searchQuery != null && searchQuery.isNotEmpty) 'searchQuery': searchQuery,
          }
      );

      final responseBody = jsonDecode(execution.responseBody);

      if (responseBody['success'] == true && responseBody['data'] != null && responseBody['data']['users'] != null) {
        final List<dynamic> usersListRaw = responseBody['data']['users'] as List<dynamic>;
        final List<aw_models.User> fetchedUsers = usersListRaw
            .map((userData) => aw_models.User.fromMap(userData as Map<String, dynamic>))
            .toList();
        final int totalFetched = responseBody['data']['total'] as int;

        if (refresh) {
          _users = fetchedUsers;
        } else {
          final existingUserIds = _users.map((u) => u.$id).toSet();
          _users.addAll(fetchedUsers.where((u) => !existingUserIds.contains(u.$id)));
        }
        _totalUsers = totalFetched;
        if (fetchedUsers.isNotEmpty || refresh) {
          _currentPage++;
        }
      } else {
        throw Exception(responseBody['error'] ?? 'Lỗi không xác định từ Cloud Function.');
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', ''); // Loại bỏ "Exception: "
      developer.log('Lỗi khi tải danh sách người dùng (admin CF): $_error', name: 'AdminUserManagementProvider');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleUserStatus(String userId, bool currentStatus) async {
    return await updateUserStatus(userId, !currentStatus);
  }

  Future<bool> updateUserStatus(String userId, bool newStatus) async {
    _error = null;
    try {
      final execution = await _appwriteService.callCloudFunction(
          AppwriteService.YOUR_CONSOLIDATED_FUNCTION_ID,
          'admin_updateUserStatus',
          {'targetUserId': userId, 'status': newStatus}
      );

      final responseBody = jsonDecode(execution.responseBody);

      if (responseBody['success'] == true) {
        final userIndex = _users.indexWhere((user) => user.$id == userId);
        if (userIndex != -1) {
          final oldUser = _users[userIndex];
          _users[userIndex] = aw_models.User.fromMap({
            ...oldUser.toMap(),
            'status': newStatus,
            '\$updatedAt': DateTime.now().toIso8601String(),
          });
          notifyListeners();
        }
        return true;
      } else {
        throw Exception(responseBody['error'] ?? 'Lỗi không xác định từ Cloud Function.');
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      developer.log('Lỗi cập nhật trạng thái (admin CF): $_error', name: 'AdminUserManagementProvider');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateUserDetailsByAdmin({
    required String userId,
    String? newName,
    String? newEmail,
    String? newPhone,
    Map<String, dynamic>? newPrefs,
    List<String>? newLabels,
  }) async {
    _error = null;
    notifyListeners();

    try {
      final Map<String, dynamic> payload = {'targetUserId': userId};
      if (newName != null) payload['newName'] = newName;
      if (newEmail != null) payload['newEmail'] = newEmail;
      if (newPhone != null) payload['newPhone'] = newPhone;
      if (newLabels != null) payload['newLabels'] = newLabels;

      final execution = await _appwriteService.callCloudFunction(
          AppwriteService.YOUR_CONSOLIDATED_FUNCTION_ID,
          'admin_updateUserDetails',
          payload
      );

      final responseBody = jsonDecode(execution.responseBody);

      if (responseBody['success'] == true) {
        final userIndex = _users.indexWhere((user) => user.$id == userId);
        if (userIndex != -1) {
          if (responseBody['data'] != null && responseBody['data']['user'] != null) {
            _users[userIndex] = aw_models.User.fromMap(responseBody['data']['user'] as Map<String, dynamic>);
          }
          notifyListeners();
        }
        return true;
      } else {
        throw Exception(responseBody['error'] ?? 'Lỗi không xác định từ Cloud Function.');
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', ''); // Hiển thị lỗi thân thiện hơn
      developer.log('Lỗi cập nhật thông tin (admin CF): $_error', name: 'AdminUserManagementProvider');
      notifyListeners();
      return false;
    }
  }
}