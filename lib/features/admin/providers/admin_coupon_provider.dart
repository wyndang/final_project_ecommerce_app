// final_project/lib/features/admin/providers/admin_coupon_provider.dart
import 'package:flutter/material.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_coupon.dart';
import 'package:final_project/models/appwrite_order.dart';
import 'package:final_project/models/appwrite_order_item.dart'; // << ADD THIS LINE
// To fetch order details
import 'package:appwrite/appwrite.dart' as aw;
import 'dart:developer' as developer;

class AdminCouponProvider with ChangeNotifier {
  final AppwriteService _appwriteService;

  AdminCouponProvider(this._appwriteService);

  List<AppwriteCoupon> _coupons = [];
  bool _isLoadingCoupons = false;
  String? _errorLoadingCoupons;

  AppwriteCoupon? _selectedCouponDetails;
  List<AppwriteOrder> _ordersForSelectedCoupon = [];
  bool _isLoadingCouponDetails = false;
  String? _errorLoadingCouponDetails;

  List<AppwriteCoupon> get coupons => _coupons;
  bool get isLoadingCoupons => _isLoadingCoupons;
  String? get errorLoadingCoupons => _errorLoadingCoupons;

  AppwriteCoupon? get selectedCouponDetails => _selectedCouponDetails;
  List<AppwriteOrder> get ordersForSelectedCoupon => _ordersForSelectedCoupon;
  bool get isLoadingCouponDetails => _isLoadingCouponDetails;
  String? get errorLoadingCouponDetails => _errorLoadingCouponDetails;

  Future<void> fetchCoupons({bool refresh = false}) async {
    if (_isLoadingCoupons && !refresh) return;
    _isLoadingCoupons = true;
    if (refresh) _coupons = [];
    _errorLoadingCoupons = null;
    notifyListeners();

    try {
      final fetchedData = await _appwriteService.adminListCoupons();
      _coupons = fetchedData['coupons'] as List<AppwriteCoupon>? ?? [];
    } catch (e) {
      _errorLoadingCoupons = "Lỗi tải danh sách mã giảm giá: ${e.toString()}";
      developer.log(_errorLoadingCoupons!, name: 'AdminCouponProvider.fetchCoupons');
    } finally {
      _isLoadingCoupons = false;
      notifyListeners();
    }
  }

  Future<bool> createCoupon(Map<String, dynamic> couponData) async {
    _isLoadingCoupons = true; // Can use a more specific loading state if needed
    _errorLoadingCoupons = null;
    notifyListeners();
    try {
      final newCoupon = await _appwriteService.adminCreateCoupon(couponData);
      if (newCoupon != null) {
        _coupons.insert(0, newCoupon);
        notifyListeners();
        return true;
      }
      _errorLoadingCoupons = "Không thể tạo mã giảm giá.";
      notifyListeners();
      return false;
    } catch (e) {
      _errorLoadingCoupons = "Lỗi tạo mã giảm giá: ${e.toString()}";
      developer.log(_errorLoadingCoupons!, name: 'AdminCouponProvider.createCoupon');
      notifyListeners();
      return false;
    } finally {
      _isLoadingCoupons = false;
    }
  }

  Future<void> fetchCouponDetails(String couponId) async {
    _isLoadingCouponDetails = true;
    _errorLoadingCouponDetails = null;
    _selectedCouponDetails = null;
    _ordersForSelectedCoupon = [];
    notifyListeners();

    try {
      _selectedCouponDetails = await _appwriteService.adminGetCouponDetails(couponId);
      if (_selectedCouponDetails != null && _selectedCouponDetails!.appliedToOrders.isNotEmpty) {
        List<AppwriteOrder> fetchedOrders = [];
        for (String orderId in _selectedCouponDetails!.appliedToOrders) {
          // Assuming adminGetOrderDetail can fetch any order by ID for admin
          final orderDetailMap = await _appwriteService.adminGetOrderDetail(orderId);
          if (orderDetailMap != null && orderDetailMap['order'] is Map<String, dynamic>) {
            final orderDataMap = orderDetailMap['order'] as Map<String, dynamic>;
            // Assuming orderDetailMap returns items and status history in a way that AppwriteOrder.fromMap can parse
            // You might need to adjust AppwriteOrder.fromMap or the data returned by adminGetOrderDetail
            final orderItems = (orderDetailMap['items'] as List<dynamic>?)
                ?.map((itemData) => AppwriteOrderItem.fromMap(itemData['id'] ?? '', orderId, itemData as Map<String, dynamic>))
                .toList() ?? [];

            fetchedOrders.add(AppwriteOrder.fromMap(
              id: orderDataMap['\$id'] ?? orderId,
              createdAt: DateTime.tryParse(orderDataMap['\$createdAt'] ?? '') ?? DateTime.now(),
              updatedAt: DateTime.tryParse(orderDataMap['\$updatedAt'] ?? '') ?? DateTime.now(),
              orderDataMap: orderDataMap,
              orderItems: orderItems,
            ));
          }
        }
        _ordersForSelectedCoupon = fetchedOrders;
      }
    } catch (e) {
      _errorLoadingCouponDetails = "Lỗi tải chi tiết mã giảm giá: ${e.toString()}";
      developer.log(_errorLoadingCouponDetails!, name: 'AdminCouponProvider.fetchCouponDetails');
    } finally {
      _isLoadingCouponDetails = false;
      notifyListeners();
    }
  }

  // This function would be called from the OrderProvider or CheckoutProvider
  // when an order using a coupon is successfully placed.
  Future<bool> markCouponAsUsed(String couponId, String orderId) async {
    try {
      final coupon = await _appwriteService.adminGetCouponDetails(couponId);
      if (coupon == null || coupon.timesUsed >= coupon.maxUses) {
        developer.log("Coupon $couponId không hợp lệ hoặc đã hết lượt sử dụng.", name: "AdminCouponProvider.markCouponAsUsed");
        return false;
      }
      final List<String> updatedAppliedOrders = List.from(coupon.appliedToOrders)..add(orderId);
      final success = await _appwriteService.adminUpdateCoupon(couponId, {
        'timesUsed': coupon.timesUsed + 1,
        'appliedToOrders': updatedAppliedOrders,
      });
      // No need to call fetchCoupons() here if this is called from user-side flow.
      // Admin list will refresh on next load.
      return success;
    } catch (e) {
      developer.log("Lỗi cập nhật lượt sử dụng coupon $couponId: $e", name: "AdminCouponProvider.markCouponAsUsed.Error");
      return false;
    }
  }
}