// final_project/lib/providers/order_provider.dart
import 'package:flutter/material.dart';
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:appwrite/models.dart' as aw_models;

class OrderProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  final AuthProvider _authProvider;

  List<AppwriteOrder> _orders = [];
  AppwriteOrder? _currentOrderDetail;
  List<AppwriteOrderStatusHistory> _currentOrderStatusHistory = [];

  bool _isLoadingOrders = false;
  bool _isLoadingMoreOrders = false;
  String? _error;
  int _currentPage = 0;
  final int _ordersPerPage = 10;
  bool _hasMoreOrders = true;
  int _totalOrders = 0;

  bool _isLoadingOrderDetailPrivate = false;
  bool _isLoadingOrderStatusHistoryPrivate = false;

  List<AppwriteOrder> get orders => [..._orders];
  AppwriteOrder? get currentOrderDetail => _currentOrderDetail;
  List<AppwriteOrderStatusHistory> get currentOrderStatusHistory => [..._currentOrderStatusHistory];
  bool get isLoadingOrders => _isLoadingOrders;
  bool get isLoadingMoreOrders => _isLoadingMoreOrders;
  bool get hasMoreOrders => _hasMoreOrders;
  String? get error => _error;
  int get totalOrders => _totalOrders;
  int get ordersFetchedCount => _orders.length;

  bool get isLoadingOrderDetail => _isLoadingOrderDetailPrivate;
  bool get isLoadingOrderStatusHistory => _isLoadingOrderStatusHistoryPrivate;

  OrderProvider({
    required AppwriteService appwriteService,
    required AuthProvider authProvider,
  })  : _appwriteService = appwriteService,
        _authProvider = authProvider {
    _authProvider.addListener(_handleAuthChange);
  }

  void _handleAuthChange() {
    if (!_authProvider.isLoggedIn) {
      _resetOrderState();
    }
  }

  void _resetOrderState() {
    _orders = [];
    _currentOrderDetail = null;
    _currentOrderStatusHistory = [];
    _error = null;
    _currentPage = 0;
    _hasMoreOrders = true;
    _isLoadingOrders = false;
    _isLoadingMoreOrders = false;
    _totalOrders = 0;
    _isLoadingOrderDetailPrivate = false;
    _isLoadingOrderStatusHistoryPrivate = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _authProvider.removeListener(_handleAuthChange);
    super.dispose();
  }

  Future<void> fetchUserOrders({bool refresh = false}) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _orders = [];
      _error = "Người dùng chưa đăng nhập.";
      notifyListeners();
      return;
    }

    if (refresh) {
      _resetOrderState();
    } else if (_isLoadingOrders || _isLoadingMoreOrders) {
      return;
    }

    if (refresh) {
      _isLoadingOrders = true;
    }
    _error = null;
    notifyListeners();

    try {
      final offset = refresh ? 0 : _currentPage * _ordersPerPage;
      // Sửa lỗi: Gọi đúng tên hàm
      final aw_models.DocumentList orderDocuments =
      await _appwriteService.getOrdersForUserPaginated(
        _authProvider.currentUser!.$id,
        _ordersPerPage,
        offset,
      );

      _totalOrders = orderDocuments.total;
      final List<AppwriteOrder> fetchedOrders = [];
      for (var doc in orderDocuments.documents) {
        // Sửa lỗi: Gọi đúng tên hàm
        final items = await _appwriteService.getOrderItemsForOrder(doc.$id);
        fetchedOrders.add(AppwriteOrder.fromAppwrite(doc, orderItems: items));
      }

      if (refresh) {
        _orders = fetchedOrders;
        _currentPage = 0;
      } else {
        _orders.addAll(fetchedOrders);
      }

      _currentPage++;
      _hasMoreOrders = _orders.length < _totalOrders;

    } catch (e) {
      _error = "Không thể tải lịch sử đơn hàng: ${e.toString()}";
      if (refresh) _orders = [];
      developer.log("OrderProvider fetchUserOrders Error: $e", name: 'OrderProvider.Error');
    }
    if (refresh) _isLoadingOrders = false;
    notifyListeners();
  }

  Future<void> fetchMoreUserOrders() async {
    if (_isLoadingMoreOrders || !_hasMoreOrders || !_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      return;
    }

    _isLoadingMoreOrders = true;
    notifyListeners();

    try {
      final offset = _currentPage * _ordersPerPage;
      // Sửa lỗi: Gọi đúng tên hàm
      final aw_models.DocumentList orderDocuments =
      await _appwriteService.getOrdersForUserPaginated(
        _authProvider.currentUser!.$id,
        _ordersPerPage,
        offset,
      );

      final List<AppwriteOrder> fetchedOrders = [];
      for (var doc in orderDocuments.documents) {
        // Sửa lỗi: Gọi đúng tên hàm
        final items = await _appwriteService.getOrderItemsForOrder(doc.$id);
        fetchedOrders.add(AppwriteOrder.fromAppwrite(doc, orderItems: items));
      }

      _orders.addAll(fetchedOrders);
      _currentPage++;
      _hasMoreOrders = _orders.length < _totalOrders;

    } catch (e) {
      _error = "Lỗi khi tải thêm đơn hàng: ${e.toString()}";
      developer.log("OrderProvider fetchMoreUserOrders Error: $e", name: 'OrderProvider.Error');
    }
    _isLoadingMoreOrders = false;
    notifyListeners();
  }


  Future<void> fetchOrderDetail(String orderId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _currentOrderDetail = null;
      _currentOrderStatusHistory = [];
      _error = "Người dùng chưa đăng nhập.";
      notifyListeners();
      return;
    }

    _isLoadingOrderDetailPrivate = true;
    _isLoadingOrderStatusHistoryPrivate = true;
    _error = null;
    notifyListeners();

    try {
      // Sửa lỗi: Gọi đúng tên hàm
      _currentOrderDetail = await _appwriteService.getSpecificOrderDetails(orderId, userId: _authProvider.currentUser!.$id);
      if (_currentOrderDetail != null) {
        if (_currentOrderDetail!.items.isEmpty) {
          // Sửa lỗi: Gọi đúng tên hàm
          final items = await _appwriteService.getOrderItemsForOrder(_currentOrderDetail!.id);
          _currentOrderDetail!.items = items;
        }
        _currentOrderStatusHistory = await _appwriteService.getOrderStatusHistory(orderId, userId: _authProvider.currentUser!.$id);
      } else {
        _currentOrderStatusHistory = [];
      }
    } catch (e) {
      _error = "Không thể tải chi tiết đơn hàng: ${e.toString()}";
      _currentOrderDetail = null;
      _currentOrderStatusHistory = [];
      developer.log("OrderProvider fetchOrderDetail Error for $orderId: $e", name: 'OrderProvider.Error');
    }

    _isLoadingOrderDetailPrivate = false;
    _isLoadingOrderStatusHistoryPrivate = false;
    notifyListeners();
  }

  void clearOrderDetail() {
    _currentOrderDetail = null;
    _currentOrderStatusHistory = [];
    // notifyListeners();
  }
}