// final_project/lib/providers/order_provider.dart
import 'package:flutter/material.dart';
import 'dart:developer' as developer;
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/models/appwrite_booking.dart';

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
  int _pendingConfirmationCount = 0;
  int _processingCount = 0;
  int _shippedCount = 0;
  int _awaitingReviewCount = 0;

  int get pendingConfirmationCount => _pendingConfirmationCount;
  int get processingCount => _processingCount;
  int get shippedCount => _shippedCount;
  int get awaitingReviewCount => _awaitingReviewCount;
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
    _calculateStatusCounts();
    notifyListeners();
  }

  void _calculateStatusCounts() {
    _pendingConfirmationCount = 0;
    _processingCount = 0;
    _shippedCount = 0;
    _awaitingReviewCount = 0;

    for (var order in _orders) {
      switch (order.orderStatus) {
        case 'pending_confirmation':
          _pendingConfirmationCount++;
          break;
        case 'processing':
        case 'confirmed':
          _processingCount++;
          break;
        case 'shipped':
          _shippedCount++;
          break;
      }

      if (order.orderStatus == 'delivered') {
        _awaitingReviewCount += order.items.where((item) => !item.isReviewed).length;
      }
    }
  }

  // =======================================================================
  // === START: FIXED `markOrderItemAsReviewed` Method =====================
  // =======================================================================
  void markOrderItemAsReviewed(String orderId, String orderItemId) {
    // Update the main orders list
    final orderIndex = _orders.indexWhere((order) => order.id == orderId);
    if (orderIndex != -1) {
      final order = _orders[orderIndex];
      final itemIndex = order.items.indexWhere((item) => item.id == orderItemId);
      if (itemIndex != -1 && !order.items[itemIndex].isReviewed) {

        // Create a new item with the updated flag using the 'copyWith' method
        final newItem = order.items[itemIndex].copyWith(isReviewed: true);

        // Create a new list of items and replace the old item
        final newItemsList = List<AppwriteOrderItem>.from(order.items);
        newItemsList[itemIndex] = newItem;

        // Replace the items list in the order object
        order.items = newItemsList;
      }
    }

    // Also update the detailed view if it's the one being displayed
    if (_currentOrderDetail?.id == orderId) {
      final order = _currentOrderDetail!;
      final itemIndex = order.items.indexWhere((item) => item.id == orderItemId);
      if (itemIndex != -1 && !order.items[itemIndex].isReviewed) {

        final newItem = order.items[itemIndex].copyWith(isReviewed: true);

        final newItemsList = List<AppwriteOrderItem>.from(order.items);
        newItemsList[itemIndex] = newItem;

        order.items = newItemsList;
      }
    }

    _calculateStatusCounts();
    notifyListeners();
    developer.log('OrderProvider: Marked item $orderItemId in order $orderId as reviewed locally.', name: 'OrderProvider.LocalUpdate');
  }
  // =======================================================================
  // === END: FIXED `markOrderItemAsReviewed` Method =======================
  // =======================================================================

  @override
  void dispose() {
    _authProvider.removeListener(_handleAuthChange);
    super.dispose();
  }

  Future<void> _fetchOrdersInternal({bool refresh = false, String? statusFilter}) async {
    final offset = refresh ? 0 : _currentPage * _ordersPerPage;

    final aw_models.DocumentList orderDocuments =
    await _appwriteService.getBookingsForUserPaginated( // SỬA LỖI: Dùng alias Booking
      _authProvider.currentUser!.$id,
      _ordersPerPage,
      offset,
      statusFilter: statusFilter,
    );

    if (refresh) {
      _totalOrders = orderDocuments.total;
    }

    if (orderDocuments.documents.isEmpty) {
      if (refresh) _orders = [];
      _hasMoreOrders = false;
      return;
    }

    final List<AppwriteOrder> fetchedOrders = orderDocuments.documents
        .map((doc) => AppwriteOrder.fromAppwrite(doc, orderItems: []))
        .toList();

    final orderIds = fetchedOrders.map((o) => o.id).toList();

    final allItemsForPage = await _appwriteService.getOrderItemsForOrderList(orderIds);

    final Map<String, List<AppwriteOrderItem>> itemsByOrderId = {};
    for (final item in allItemsForPage) {
      itemsByOrderId.putIfAbsent(item.orderId, () => []).add(item);
    }

    for (final order in fetchedOrders) {
      order.items = itemsByOrderId[order.id] ?? [];
    }

    if (refresh) {
      _orders = fetchedOrders;
      _currentPage = 0;
    } else {
      _orders.addAll(fetchedOrders);
    }

    _currentPage++;
    _hasMoreOrders = _orders.length < _totalOrders;
  }

  Future<void> fetchUserOrders({bool refresh = false, String? statusFilter}) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _orders = [];
      _error = "User is not logged in.";
      if (refresh) _isLoadingOrders = false;
      notifyListeners();
      return;
    }

    if ((refresh && _isLoadingOrders) || (!refresh && _isLoadingMoreOrders)) {
      return;
    }

    if (refresh) {
      _resetOrderState();
      _isLoadingOrders = true;
    } else {
      _isLoadingMoreOrders = true;
    }
    _error = null;
    notifyListeners();

    try {
      await _fetchOrdersInternal(refresh: refresh, statusFilter: statusFilter);
      _calculateStatusCounts();
    } catch (e) {
      _error = "Could not load order history: ${e.toString()}";
      if (refresh) _orders = [];
      developer.log("OrderProvider fetchUserOrders Error: $e", name: 'OrderProvider.Error');
    } finally {
      if (refresh) {
        _isLoadingOrders = false;
      } else {
        _isLoadingMoreOrders = false;
      }
      notifyListeners();
    }
  }

  Future<void> fetchMoreUserOrders({String? statusFilter}) async {
    if (_isLoadingMoreOrders || !_hasMoreOrders || !_authProvider.isLoggedIn) {
      return;
    }
    await fetchUserOrders(refresh: false, statusFilter: statusFilter);
  }

  Future<void> fetchOrderDetail(String orderId) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _currentOrderDetail = null;
      _currentOrderStatusHistory = [];
      _error = "User is not logged in.";
      notifyListeners();
      return;
    }
    _isLoadingOrderDetailPrivate = true;
    _isLoadingOrderStatusHistoryPrivate = true;
    _error = null;
    notifyListeners();

    try {
      // BƯỚC 1: Fetch AppwriteBooking object
      final AppwriteBooking? bookingDetail =
      await _appwriteService.getSpecificBookingDetails(orderId, userId: _authProvider.currentUser!.$id); // SỬA LỖI: Dùng alias Booking

      if (bookingDetail != null) {
        // BƯỚC 2: Chuyển đổi AppwriteBooking sang AppwriteOrder
        _currentOrderDetail = AppwriteOrder.fromAppwriteBooking(bookingDetail);

        // BƯỚC 3: Fetch status history như bình thường
        _currentOrderStatusHistory = await _appwriteService.getOrderStatusHistory(orderId, userId: _authProvider.currentUser!.$id);
      } else {
        _currentOrderDetail = null; // Gán null nếu không tìm thấy
        _currentOrderStatusHistory = [];
      }
    } catch (e) {
      _error = "Could not load order details: ${e.toString()}";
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
    notifyListeners();
  }

  Future<bool> cancelOrder(String orderId, String reason) async {
    if (_currentOrderDetail == null || _currentOrderDetail!.id != orderId) {
      _error = "Invalid order to cancel.";
      notifyListeners();
      return false;
    }
    _isLoadingOrderDetailPrivate = true;
    _error = null;
    notifyListeners();
    try {
      await _appwriteService.updateBooking(orderId, { // SỬA LỖI: Dùng alias Booking
        'orderStatus': 'cancelled',
        'cancellationReason': reason,
      });
      await _appwriteService.createOrderStatusHistoryRecord(
          orderId: orderId,
          status: 'cancelled',
          description: 'User cancelled the order with reason: $reason',
          userIdForPermission: _currentOrderDetail!.userId
      );
      await fetchOrderDetail(orderId);
      return true;
    } catch (e) {
      _error = "Error cancelling order: ${e.toString()}";
      developer.log(_error!, name: "OrderProvider.Error");
      return false;
    } finally {
      _isLoadingOrderDetailPrivate = false;
      notifyListeners();
    }
  }

  Future<bool> requestReturn(String orderId, String reason) async {
    if (_currentOrderDetail == null || _currentOrderDetail!.id != orderId) {
      _error = "Invalid order for return request.";
      notifyListeners();
      return false;
    }
    _isLoadingOrderDetailPrivate = true;
    _error = null;
    notifyListeners();
    try {
      await _appwriteService.updateBooking(orderId, { // SỬA LỖI: Dùng alias Booking
        'returnRequestStatus': 'pending',
        'returnRequestReason': reason,
      });
      await _appwriteService.createOrderStatusHistoryRecord(
          orderId: orderId,
          status: 'return_pending',
          description: 'User requested a return with reason: $reason',
          userIdForPermission: _currentOrderDetail!.userId
      );
      await fetchOrderDetail(orderId);
      return true;
    } catch (e) {
      _error = "Error sending return request: ${e.toString()}";
      developer.log(_error!, name: "OrderProvider.Error");
      return false;
    } finally {
      _isLoadingOrderDetailPrivate = false;
      notifyListeners();
    }
  }
}