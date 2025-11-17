// final_project/lib/features/admin/providers/admin_order_provider.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
// Import constants from main.dart
import 'package:final_project/main.dart' as main_constants;
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/models/appwrite_user_profile.dart';
import 'dart:developer' as developer;

class AdminOrderProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  final aw.Databases _databases;

  AdminOrderProvider(this._appwriteService) : _databases = _appwriteService.databases;

  List<AppwriteOrder> _orders = [];
  bool _isLoadingOrders = false;
  String? _errorLoadingOrders;
  int _ordersTotal = 0;
  int _ordersCurrentPage = 0;
  final int _ordersPerPage = 20;

  AppwriteOrder? _currentOrderDetail;
  List<AppwriteOrderStatusHistory> _currentOrderStatusHistory = [];
  bool _isLoadingOrderDetail = false;
  String? _errorLoadingDetail;

  bool _isUpdatingStatus = false;

  List<AppwriteOrder> get orders => _orders;
  bool get isLoadingOrders => _isLoadingOrders;
  String? get errorLoadingOrders => _errorLoadingOrders;
  int get ordersTotal => _ordersTotal;
  bool get hasMoreOrders => _orders.length < _ordersTotal;

  AppwriteOrder? get currentOrderDetail => _currentOrderDetail;
  List<AppwriteOrderStatusHistory> get currentOrderStatusHistory => _currentOrderStatusHistory;
  bool get isLoadingOrderDetail => _isLoadingOrderDetail;
  String? get errorLoadingDetail => _errorLoadingDetail;
  bool get isUpdatingStatus => _isUpdatingStatus;

  // =======================================================================
  // === START: HÀM fetchOrders ĐÃ ĐƯỢC TỐI ƯU ===========================
  // =======================================================================
  Future<void> fetchOrders({
    bool refresh = false,
    DateTime? startDate,
    DateTime? endDate,
    String? statusFilter,
  }) async {
    if (refresh) {
      _ordersCurrentPage = 0;
      _orders = [];
      _ordersTotal = 0;
    }
    if (_isLoadingOrders && !refresh) return;
    if (!hasMoreOrders && !refresh && _orders.isNotEmpty && startDate == null && endDate == null && statusFilter == null) return;


    _isLoadingOrders = true;
    _errorLoadingOrders = null;
    if (_ordersCurrentPage == 0 || refresh) {
      notifyListeners();
    }

    try {
      // BƯỚC 1: Tạo query để lấy danh sách các đơn hàng
      List<String> queries = [
        aw.Query.limit(_ordersPerPage),
        aw.Query.offset(_ordersCurrentPage * _ordersPerPage),
        aw.Query.orderDesc('\$createdAt'),
      ];

      if (startDate != null) {
        queries.add(aw.Query.greaterThanEqual('\$createdAt', startDate.toIso8601String()));
      }
      if (endDate != null) {
        final endOfDay = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
        queries.add(aw.Query.lessThanEqual('\$createdAt', endOfDay.toIso8601String()));
      }
      if (statusFilter != null && statusFilter.isNotEmpty) {
        queries.add(aw.Query.equal('orderStatus', statusFilter));
      }

      // BƯỚC 2: Gọi CSDL để lấy các document đơn hàng
      final response = await _databases.listDocuments(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        queries: queries,
      );

      final List<aw_models.Document> orderDocs = response.documents;
      _ordersTotal = response.total;

      if (orderDocs.isEmpty) {
        if(refresh) _orders = [];
        _isLoadingOrders = false;
        notifyListeners();
        return;
      }

      // BƯỚC 3: Tạo các object AppwriteOrder mà không cần item (rất nhanh)
      final fetchedOrders = orderDocs
          .map((doc) => AppwriteOrder.fromAppwrite(doc, orderItems: []))
          .toList();

      // BƯỚC 4 (TỐI ƯU): Lấy ID của tất cả đơn hàng vừa tải
      final orderIds = fetchedOrders.map((o) => o.id).toList();

      // Gọi service để lấy TẤT CẢ item cho các đơn hàng này trong 1 lần duy nhất
      final allItemsForPage = await _appwriteService.getOrderItemsForOrderList(orderIds);

      // BƯỚC 5: Map các item về lại đúng đơn hàng của chúng
      final Map<String, List<AppwriteOrderItem>> itemsByOrderId = {};
      for (final item in allItemsForPage) {
        itemsByOrderId.putIfAbsent(item.orderId, () => []).add(item);
      }
      for (final order in fetchedOrders) {
        order.items = itemsByOrderId[order.id] ?? [];
      }

      // BƯỚC 6: Cập nhật state với danh sách đơn hàng đã có đủ item
      if (refresh) {
        _orders = fetchedOrders;
      } else {
        _orders.addAll(fetchedOrders);
      }

      if (fetchedOrders.isNotEmpty) {
        _ordersCurrentPage++;
      }

    } catch (e) {
      _errorLoadingOrders = "Lỗi tải danh sách đơn hàng: ${e.toString()}";
      developer.log(_errorLoadingOrders!, name: 'AdminOrderProvider.fetchOrders');
    } finally {
      _isLoadingOrders = false;
      notifyListeners();
    }
  }
  // =======================================================================
  // === END: HÀM fetchOrders ĐÃ ĐƯỢC TỐI ƯU =============================
  // =======================================================================

  Future<void> fetchOrderDetail(String orderId) async {
    _isLoadingOrderDetail = true;
    _errorLoadingDetail = null;
    _currentOrderDetail = null;
    _currentOrderStatusHistory = [];
    notifyListeners();

    try {
      final orderDoc = await _databases.getDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        documentId: orderId,
      );
      final items = await _appwriteService.getOrderItemsForOrder(orderId);
      _currentOrderDetail = AppwriteOrder.fromAppwrite(orderDoc, orderItems: items);
      _currentOrderStatusHistory = await _appwriteService.getOrderStatusHistory(orderId);
    } catch (e) {
      _errorLoadingDetail = "Lỗi tải chi tiết đơn hàng: ${e.toString()}";
      developer.log(_errorLoadingDetail!, name: 'AdminOrderProvider.fetchOrderDetail');
    } finally {
      _isLoadingOrderDetail = false;
      notifyListeners();
    }
  }

  Future<bool> updateOrderStatus(
      String orderId,
      String newStatus,
      String adminId, {
        String? adminNotes,
        required BuildContext context,
      }) async {
    if (_currentOrderDetail == null || _currentOrderDetail!.id != orderId) {
      _errorLoadingDetail = "Không có đơn hàng nào được chọn để cập nhật.";
      notifyListeners();
      return false;
    }
    if (_currentOrderDetail!.loyaltyPointsAwarded && newStatus.toLowerCase() == 'delivered') {
      developer.log("AdminOrderProvider: Điểm đã được cộng cho đơn hàng $orderId trước đó (client-side check).", name: "AdminOrderProvider");
      if (_currentOrderDetail!.orderStatus == newStatus) return true;
    }

    _isUpdatingStatus = true;
    _errorLoadingDetail = null;
    notifyListeners();

    try {
      final String? orderUserId = _currentOrderDetail!.userId;
      final double orderTotalAmount = _currentOrderDetail!.finalTotalAmount;
      final bool alreadyAwarded = _currentOrderDetail!.loyaltyPointsAwarded;

      await _databases.updateDocument(
        databaseId: main_constants.APPWRITE_DATABASE_ID,
        collectionId: main_constants.ORDERS_COLLECTION_ID,
        documentId: orderId,
        data: {'orderStatus': newStatus},
      );

      String description = 'Admin ($adminId) đã cập nhật trạng thái.';
      if (adminNotes != null && adminNotes.isNotEmpty) {
        description += ' Ghi chú: $adminNotes';
      }
      await _appwriteService.createOrderStatusHistoryRecord(
          orderId: orderId,
          status: newStatus,
          description: description,
          userIdForPermission: orderUserId
      );

      if (newStatus.toLowerCase() == 'delivered' && !alreadyAwarded && orderUserId != null && orderUserId.isNotEmpty) {
        developer.log("AdminOrderProvider: Đơn hàng $orderId chuyển sang 'delivered', chưa cộng điểm. Tiến hành cộng điểm client-side.", name: "AdminOrderProvider");
        try {
          final userProfileProvider = Provider.of<UserProfileProvider>(context, listen: false);
          await userProfileProvider.loadUserProfile(orderUserId);
          AppwriteUserProfile? userProfile = userProfileProvider.userProfile;

          if (userProfile != null && userProfile.userId == orderUserId) {
            int pointsEarned = (orderTotalAmount / 10000).floor();
            if (pointsEarned > 0) {
              final int newTotalPoints = userProfile.loyaltyPoints + pointsEarned;
              bool pointUpdateSuccess = await userProfileProvider.updateProfileData(loyaltyPoints: newTotalPoints);
              if (pointUpdateSuccess) {
                developer.log("AdminOrderProvider (Client): Cộng $pointsEarned điểm cho user $orderUserId. Tổng mới: $newTotalPoints.", name: "AdminOrderProvider");
                await _appwriteService.markOrderAsPointsAwarded(orderId);
              } else {
                developer.log("AdminOrderProvider (Client): Lỗi cập nhật điểm cho user $orderUserId. Lỗi: ${userProfileProvider.error}", name: "AdminOrderProvider.Error");
              }
            } else {
              developer.log("AdminOrderProvider (Client): Không đủ điều kiện cộng điểm cho đơn $orderId (User: $orderUserId, Total: $orderTotalAmount).", name: "AdminOrderProvider");
              await _appwriteService.markOrderAsPointsAwarded(orderId);
            }
          } else {
            developer.log("AdminOrderProvider (Client): Không tìm thấy UserProfile cho user $orderUserId để cộng điểm.", name: "AdminOrderProvider.Warning");
            await _appwriteService.markOrderAsPointsAwarded(orderId);
          }
        } catch (e) {
          developer.log("AdminOrderProvider (Client): Lỗi trong quá trình cộng điểm: ${e.toString()}", name: "AdminOrderProvider.Error");
        }
      }

      await fetchOrderDetail(orderId); // Refresh detail
      return true;
    } on aw.AppwriteException catch (e) {
      _errorLoadingDetail = "Lỗi cập nhật trạng thái đơn hàng: ${e.message}";
      developer.log(_errorLoadingDetail!, name: 'AdminOrderProvider.updateOrderStatus');
      return false;
    } catch (e) {
      _errorLoadingDetail = "Lỗi không xác định khi cập nhật trạng thái: ${e.toString()}";
      developer.log(_errorLoadingDetail!, name: 'AdminOrderProvider.updateOrderStatus.GenericError');
      return false;
    }
    finally {
      _isUpdatingStatus = false;
      notifyListeners();
    }
  }
}