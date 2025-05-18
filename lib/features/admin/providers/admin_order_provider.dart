// final_project/lib/features/admin/providers/admin_order_provider.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart';
import 'package:final_project/models/appwrite_order_status_history.dart';
import 'package:final_project/main.dart' show APPWRITE_DATABASE_ID, ORDERS_COLLECTION_ID;
import 'package:final_project/providers/user_profile_provider.dart'; // << THÊM IMPORT
import 'package:final_project/models/appwrite_user_profile.dart';   // << THÊM IMPORT
import 'dart:developer' as developer;

class AdminOrderProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  final aw.Databases _databases;

  // Inject UserProfileProvider hoặc lấy qua context trong hàm
  // Để đơn giản, sẽ lấy UserProfileProvider qua context
  // final UserProfileProvider _userProfileProvider;

  AdminOrderProvider(this._appwriteService) : _databases = _appwriteService.databases;
  // required UserProfileProvider userProfileProvider}) // Thêm nếu inject
  // : _appwriteService = appwriteService,
  //   _databases = appwriteService.databases,
  //   _userProfileProvider = userProfileProvider;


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

      final response = await _databases.listDocuments(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
        queries: queries,
      );

      final List<AppwriteOrder> fetchedOrders = [];
      for (var doc in response.documents) {
        final items = await _appwriteService.getOrderItemsForOrder(doc.$id);
        fetchedOrders.add(AppwriteOrder.fromAppwrite(doc, orderItems: items));
      }

      if (refresh) {
        _orders = fetchedOrders;
      } else {
        _orders.addAll(fetchedOrders);
      }
      _ordersTotal = response.total;
      if (fetchedOrders.isNotEmpty || refresh) {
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

  Future<void> fetchOrderDetail(String orderId) async {
    _isLoadingOrderDetail = true;
    _errorLoadingDetail = null;
    _currentOrderDetail = null;
    _currentOrderStatusHistory = [];
    notifyListeners();

    try {
      final orderDoc = await _databases.getDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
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
        required BuildContext context, // << THÊM BuildContext
      }) async {
    if (_currentOrderDetail == null || _currentOrderDetail!.id != orderId) {
      _errorLoadingDetail = "Không có đơn hàng nào được chọn để cập nhật.";
      notifyListeners();
      return false;
    }
    // Kiểm tra xem điểm đã được cộng cho đơn hàng này chưa, nếu client-side logic
    if (_currentOrderDetail!.loyaltyPointsAwarded && newStatus.toLowerCase() == 'delivered') {
      developer.log("AdminOrderProvider: Điểm đã được cộng cho đơn hàng $orderId trước đó (client-side check).", name: "AdminOrderProvider");
      // Vẫn cập nhật trạng thái nếu trạng thái hiện tại khác newStatus
      if (_currentOrderDetail!.orderStatus == newStatus) return true;
    }


    _isUpdatingStatus = true;
    _errorLoadingDetail = null;
    notifyListeners();

    try {
      final String? orderUserId = _currentOrderDetail!.userId;
      final double orderTotalAmount = _currentOrderDetail!.finalTotalAmount;
      final bool alreadyAwarded = _currentOrderDetail!.loyaltyPointsAwarded; // Trạng thái cộng điểm hiện tại của đơn hàng

      await _databases.updateDocument(
        databaseId: APPWRITE_DATABASE_ID,
        collectionId: ORDERS_COLLECTION_ID,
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
          description: description);

      // --- LOGIC CỘNG ĐIỂM THƯỞNG CLIENT-SIDE ---
      if (newStatus.toLowerCase() == 'delivered' && !alreadyAwarded && orderUserId != null && orderUserId.isNotEmpty) {
        developer.log("AdminOrderProvider: Đơn hàng $orderId chuyển sang 'delivered', chưa cộng điểm. Tiến hành cộng điểm client-side.", name: "AdminOrderProvider");
        try {
          final userProfileProvider = Provider.of<UserProfileProvider>(context, listen: false);

          // Load profile của user để đảm bảo có dữ liệu mới nhất
          // Điều này quan trọng nếu profile có thể đã thay đổi bởi một tiến trình khác
          await userProfileProvider.loadUserProfile(orderUserId);
          AppwriteUserProfile? userProfile = userProfileProvider.userProfile;

          if (userProfile != null && userProfile.userId == orderUserId) {
            int pointsEarned = 0;
            if (orderTotalAmount > 0) {
              pointsEarned = (orderTotalAmount / 10000).floor(); // Ví dụ: 1 điểm / 10,000 VND
            }

            if (pointsEarned > 0) {
              final int newTotalPoints = userProfile.loyaltyPoints + pointsEarned;
              bool pointUpdateSuccess = await userProfileProvider.updateProfileData(
                loyaltyPoints: newTotalPoints,
              );
              if (pointUpdateSuccess) {
                developer.log("AdminOrderProvider (Client): Cộng $pointsEarned điểm cho user $orderUserId. Tổng mới: $newTotalPoints.", name: "AdminOrderProvider");
                // Đánh dấu đơn hàng đã cộng điểm
                await _appwriteService.markOrderAsPointsAwarded(orderId);
              } else {
                developer.log("AdminOrderProvider (Client): Lỗi cập nhật điểm cho user $orderUserId. Lỗi: ${userProfileProvider.error}", name: "AdminOrderProvider.Error");
              }
            } else {
              developer.log("AdminOrderProvider (Client): Không đủ điều kiện cộng điểm cho đơn $orderId (User: $orderUserId, Total: $orderTotalAmount).", name: "AdminOrderProvider");
              // Vẫn đánh dấu đã xử lý để không thử lại
              await _appwriteService.markOrderAsPointsAwarded(orderId);
            }
          } else {
            developer.log("AdminOrderProvider (Client): Không tìm thấy UserProfile cho user $orderUserId để cộng điểm.", name: "AdminOrderProvider.Warning");
            // Có thể vẫn nên đánh dấu đơn hàng đã xử lý để tránh lặp lại
            await _appwriteService.markOrderAsPointsAwarded(orderId);
          }
        } catch (e) {
          developer.log("AdminOrderProvider (Client): Lỗi trong quá trình cộng điểm: ${e.toString()}", name: "AdminOrderProvider.Error");
          // Không nên để lỗi này làm hỏng flow chính, chỉ log lại
        }
      }
      // --- KẾT THÚC LOGIC CỘNG ĐIỂM THƯỞNG ---

      await fetchOrderDetail(orderId);
      _isUpdatingStatus = false;
      notifyListeners();
      return true;
    } on aw.AppwriteException catch (e) {
      _errorLoadingDetail = "Lỗi cập nhật trạng thái đơn hàng: ${e.message}";
      developer.log(_errorLoadingDetail!, name: 'AdminOrderProvider.updateOrderStatus');
      _isUpdatingStatus = false;
      notifyListeners();
      return false;
    }
  }
}