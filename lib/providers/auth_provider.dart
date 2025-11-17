// final_project/lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as aw_models;
import 'dart:developer' as developer;
import 'dart:convert'; // <-- THÊM IMPORT NÀY
import 'package:final_project/main.dart' as main_app; // <-- THÊM IMPORT NÀY
import 'package:appwrite/enums.dart'; // <-- #### SỬA LỖI: THÊM IMPORT NÀY ####

class AuthProvider with ChangeNotifier {
  final Account _account;
  final Functions _functions; // <-- THÊM DÒNG NÀY

  aw_models.User? _currentUser;
  bool _isLoading = false;
  String? _error;
  bool _isAdmin = false;
  bool _isInAdminView = false;

  aw_models.User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _isAdmin;
  bool get isInAdminView => _isInAdminView;

  // Sửa constructor: Thêm Functions
  AuthProvider(this._account, this._functions) { // <-- SỬA DÒNG NÀY
    _checkCurrentUser();
  }

  Future<void> _checkCurrentUser() async {
    _setLoading(true);
    _setError(null);
    try {
      _currentUser = await _account.get();
      if (_currentUser != null) {
        _isAdmin = _currentUser!.labels.contains('admin');
        developer.log("Current user: ${_currentUser!.email}, isAdmin (via label 'admin'): $_isAdmin");
      } else {
        _isAdmin = false;
        _isInAdminView = false;
      }
    } on AppwriteException catch (e) {
      _currentUser = null;
      _isAdmin = false;
      _isInAdminView = false;
      if (e.code != 401) {
        developer.log("AuthProvider _checkCurrentUser AppwriteException: ${e.code} - ${e.message}", name: "AuthProvider.Error");
      }
    } catch (e) {
      developer.log("AuthProvider _checkCurrentUser Unexpected error: $e", name: "AuthProvider.Error");
      _currentUser = null;
      _isAdmin = false;
      _isInAdminView = false;
    }
    _setLoading(false);
  }

  // ... (Các hàm _checkAdminStatusViaFunction, switchToAdminView, switchToUserView, refreshCurrentUser giữ nguyên) ...
  void switchToAdminView() {
    if (isAdmin && !_isInAdminView) {
      _isInAdminView = true;
      notifyListeners();
    }
  }

  void switchToUserView() {
    if (_isInAdminView) {
      _isInAdminView = false;
      notifyListeners();
    }
  }

  Future<void> refreshCurrentUser() async {
    try {
      _currentUser = await _account.get();
      if (_currentUser != null) {
        _isAdmin = _currentUser!.labels.contains('admin');
        developer.log("Refreshed user: ${_currentUser!.email}, isAdmin (via label 'admin'): $_isAdmin");
      } else {
        _isAdmin = false;
        _isInAdminView = false;
      }
      notifyListeners();
    } on AppwriteException catch (e) {
      developer.log("AuthProvider: Error refreshing current user: ${e.message}", name: "AuthProvider.Error");
      if (e.code == 401) {
        _currentUser = null;
        _isAdmin = false;
        _isInAdminView = false;
        notifyListeners();
      }
    } catch (e) {
      developer.log("AuthProvider: Unexpected error refreshing user: $e", name: "AuthProvider.Error");
      _currentUser = null;
      _isAdmin = false;
      _isInAdminView = false;
      notifyListeners();
    }
  }

  void _setLoading(bool loading) {
    if (_isLoading == loading) return;
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? errorMsg) {
    if (_error == errorMsg) return;
    _error = errorMsg;
    notifyListeners();
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String name,
  }) async {
    _setLoading(true);
    _setError(null);
    _isInAdminView = false;
    try {
      await _account.create(
        userId: ID.unique(),
        email: email,
        password: password,
        name: name,
      );
      // Sau khi tạo tài khoản, đăng nhập luôn
      await _account.createEmailPasswordSession(
        email: email,
        password: password,
      );
      _currentUser = await _account.get();
      if (_currentUser != null) {
        _isAdmin = _currentUser!.labels.contains('admin');
        developer.log("Registered and logged in user: ${_currentUser!.email}, isAdmin: $_isAdmin");

        // === GỌI FUNCTION DI TRÚ ===
        _triggerGuestBookingMigration(); // Không cần await
        // ===========================

      } else {
        _isAdmin = false;
      }
      _setLoading(false);
      return true;
    } on AppwriteException catch (e) {
      _currentUser = null;
      _isAdmin = false;
      _setError(e.message ?? "Đăng ký thất bại. Email có thể đã tồn tại hoặc mật khẩu không đủ mạnh.");
      _setLoading(false);
      developer.log("AuthProvider register AppwriteException: ${e.code} - ${e.message}", name: "AuthProvider.Error");
      return false;
    } catch (e) {
      _currentUser = null;
      _isAdmin = false;
      _setError("Lỗi không mong muốn khi đăng ký: ${e.toString()}");
      _setLoading(false);
      developer.log("AuthProvider register Unexpected error: $e", name: "AuthProvider.Error");
      return false;
    }
  }

  // === THÊM HÀM MỚI NÀY ===
  Future<void> _triggerGuestBookingMigration() async {
    if (!isLoggedIn || _currentUser == null) return;

    developer.log("Triggering guest booking migration for ${_currentUser!.email}...", name: "AuthProvider.Migration");

    try {
      final payload = {
        "action": "migrateGuestBookings"
      };

      // Giả sử ID function được định nghĩa trong main.dart
      final result = await _functions.createExecution(
        // SỬA LỖI: Dùng đúng tên biến function ID từ main.dart
        functionId: main_app.YOUR_MIGRATE_GUEST_ORDERS_FUNCTION_ID,
        body: jsonEncode(payload),
        method: ExecutionMethod.pOST,
      );

      // SỬA LỖI: Dùng responseStatusCode thay vì statusCode
      if (result.responseStatusCode == 200) {
        final responseBody = jsonDecode(result.responseBody);
        if (responseBody['success'] == true) {
          developer.log("Guest booking migration successful: ${result.responseBody}", name: "AuthProvider.Migration");
        } else {
          developer.log("Migration function returned success=false: ${responseBody['error']}", name: "AuthProvider.Migration.Warning");
        }
      } else {
        // SỬA LỖI: Dùng responseStatusCode thay vì statusCode
        developer.log("Migration function call failed: ${result.responseStatusCode} - ${result.responseBody}", name: "AuthProvider.Migration.Error");
      }
    } on AppwriteException catch (e) {
      developer.log("AppwriteException during migration call: ${e.message}", name: "AuthProvider.Migration.Error");
    } catch (e) {
      developer.log("Unexpected error during migration call: $e", name: "AuthProvider.Migration.Error");
    }
  }
  // === KẾT THÚC HÀM MỚI ===

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _setError(null);
    _isInAdminView = false;

    // Xóa session cũ nếu có
    if (isLoggedIn) {
      try {
        await _account.deleteSession(sessionId: 'current');
        _currentUser = null;
        _isAdmin = false;
      } catch (e) {
        developer.log("AuthProvider: Error deleting existing session - $e. Proceeding with login attempt.", name: "AuthProvider.Warning");
        _currentUser = null;
        _isAdmin = false;
      }
    }

    try {
      await _account.createEmailPasswordSession(
        email: email,
        password: password,
      );
      _currentUser = await _account.get();
      if (_currentUser != null) {
        _isAdmin = _currentUser!.labels.contains('admin');
        developer.log("Logged in user: ${_currentUser!.email}, isAdmin: $_isAdmin");
      } else {
        _isAdmin = false;
      }
      _setLoading(false);
      return true;
    } on AppwriteException catch (e) {
      _currentUser = null;
      _isAdmin = false;
      if (e.code == 401) {
        _setError("Email hoặc mật khẩu không đúng. Vui lòng thử lại.");
      } else if (e.message != null && e.message!.toLowerCase().contains("rate limit")) {
        _setError("Bạn đã thử quá nhiều lần. Vui lòng đợi và thử lại sau.");
      } else {
        _setError(e.message ?? "Đăng nhập thất bại.");
      }
      _setLoading(false);
      developer.log("AuthProvider login AppwriteException: ${e.code} - ${e.message}", name: "AuthProvider.Error");
      return false;
    } catch (e) {
      _currentUser = null;
      _isAdmin = false;
      _setError("Lỗi không mong muốn khi đăng nhập: ${e.toString()}");
      _setLoading(false);
      developer.log("AuthProvider login Unexpected error: $e", name: "AuthProvider.Error");
      return false;
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    _setError(null);
    try {
      if (isLoggedIn) {
        await _account.deleteSession(sessionId: 'current');
      }
    } on AppwriteException catch (e) {
      _setError(e.message ?? "Đăng xuất thất bại.");
      developer.log("AuthProvider Logout AppwriteException: ${e.code} - ${e.message}", name: "AuthProvider.Warning");
    } catch (e) {
      _setError("Lỗi không mong muốn khi đăng xuất: ${e.toString()}");
      developer.log("AuthProvider Logout Unexpected Error: $e", name: "AuthProvider.Error");
    } finally {
      _currentUser = null;
      _isAdmin = false;
      _isInAdminView = false;
      _setLoading(false);
    }
  }
}