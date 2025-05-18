// final_project/lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/main.dart'; // Để truy cập 'teams' instance (cần khởi tạo teams trong main.dart)

// THAY 'your_actual_admin_team_id' BẰNG TEAM ID THỰC TẾ CỦA BẠN TỪ APPWRITE CONSOLE
const String TEAM_ID_ADMINS = 'admin';

class AuthProvider with ChangeNotifier {
  final Account _account;
  final Teams _teams;

  aw_models.User? _currentUser;
  bool _isLoading = false;
  String? _error;
  bool _isAdmin = false;
  bool _isInAdminView = false; // Theo dõi admin đang ở view nào

  aw_models.User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _isAdmin;
  bool get isInAdminView => _isInAdminView;

  AuthProvider(this._account, this._teams) {
    _checkCurrentUser();
  }

  Future<void> _checkCurrentUser() async {
    _setLoading(true);
    _setError(null);
    try {
      _currentUser = await _account.get();
      if (_currentUser != null) {
        await _checkAdminStatus();
        // Không tự động chuyển sang admin view ở đây, để cho LoginScreen hoặc AdminLayoutScreen quyết định
      } else {
        _isAdmin = false;
        _isInAdminView = false;
      }
    } on AppwriteException catch (e) {
      _currentUser = null;
      _isAdmin = false;
      _isInAdminView = false;
      if (e.code != 401 && e.code != 404) { // Bỏ qua lỗi 404 cho team nếu user chưa đăng nhập
        print("AuthProvider _checkCurrentUser AppwriteException: ${e.code} - ${e.message}");
      }
    } catch (e) {
      print("AuthProvider _checkCurrentUser Unexpected error: $e");
      _currentUser = null;
      _isAdmin = false;
      _isInAdminView = false;
    }
    _setLoading(false);
  }

  Future<void> _checkAdminStatus() async {
    if (_currentUser == null) {
      _isAdmin = false;
      // Không cần notify ở đây vì _checkCurrentUser sẽ handle
      return;
    }
    try {
      final teamList = await _teams.listMemberships(
          teamId: TEAM_ID_ADMINS,
          queries: [Query.equal('userId', _currentUser!.$id), Query.limit(1)]
      );
      _isAdmin = teamList.memberships.isNotEmpty;
    } on AppwriteException catch (e) {
      print("AuthProvider _checkAdminStatus AppwriteException (Team ID: $TEAM_ID_ADMINS): ${e.code} - ${e.message}");
      _isAdmin = false;
    } catch (e) {
      print("AuthProvider _checkAdminStatus Unexpected error: $e");
      _isAdmin = false;
    }
  }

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
    // Không set _isLoading = true ở đây để tránh nhấp nháy không cần thiết
    try {
      _currentUser = await _account.get();
      if (_currentUser != null) {
        await _checkAdminStatus();
      } else {
        _isAdmin = false;
        _isInAdminView = false; // Reset khi user là null
      }
      notifyListeners();
    } on AppwriteException catch (e) {
      print("AuthProvider: Error refreshing current user: ${e.message}");
      if (e.code == 401) {
        _currentUser = null;
        _isAdmin = false;
        _isInAdminView = false;
        notifyListeners();
      }
    } catch (e) {
      print("AuthProvider: Unexpected error refreshing user: $e");
      _currentUser = null;
      _isAdmin = false;
      _isInAdminView = false;
      notifyListeners(); // Thông báo để UI cập nhật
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
    _isInAdminView = false; // User mới đăng ký không ở admin view
    try {
      await _account.create(
        userId: ID.unique(),
        email: email,
        password: password,
        name: name,
      );
      await _account.createEmailPasswordSession(
        email: email,
        password: password,
      );
      _currentUser = await _account.get();
      if (_currentUser != null) {
        await _checkAdminStatus(); // Admin status sẽ là false cho user mới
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
      return false;
    } catch (e) {
      _currentUser = null;
      _isAdmin = false;
      _setError("Lỗi không mong muốn khi đăng ký: ${e.toString()}");
      _setLoading(false);
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _setError(null);
    _isInAdminView = false; // Reset khi login, AdminLayoutScreen sẽ set lại nếu cần

    if (isLoggedIn) {
      try {
        await _account.deleteSession(sessionId: 'current');
        _currentUser = null;
        _isAdmin = false;
      } catch (e) {
        print("AuthProvider: Error deleting existing session - $e. Proceeding with login attempt.");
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
        await _checkAdminStatus();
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
      return false;
    } catch (e) {
      _currentUser = null;
      _isAdmin = false;
      _setError("Lỗi không mong muốn khi đăng nhập: ${e.toString()}");
      _setLoading(false);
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
      print("AuthProvider Logout AppwriteException: ${e.code} - ${e.message}");
    } catch (e) {
      _setError("Lỗi không mong muốn khi đăng xuất: ${e.toString()}");
      print("AuthProvider Logout Unexpected Error: $e");
    } finally {
      _currentUser = null;
      _isAdmin = false;
      _isInAdminView = false; // Quan trọng: Reset khi logout
      _setLoading(false); // NotifyListeners đã được gọi trong _setLoading
    }
  }
}