// final_project/lib/models/appwrite_order.dart
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/models/appwrite_order_item.dart';

class AppwriteOrder {
  final String id;
  final String? userId;
  final String customerEmail;
  final String recipientName;
  final String phone;
  final String streetAddress;
  final String ward;
  final String district;
  final String city;
  final String shippingAddressFull;
  final double itemsTotalAmount;
  final double shippingFee;
  final double taxAmount;
  final double discountAmount;
  final String? discountCode;
  final int loyaltyPointsUsed;
  final double loyaltyDiscountAmount;
  final double finalTotalAmount;
  final String paymentMethod;
  final String paymentStatus;
  String orderStatus;
  final String? notes;
  final bool loyaltyPointsAwarded; // << THÊM TRƯỜNG NÀY
  final DateTime createdAt;
  final DateTime updatedAt;
  List<AppwriteOrderItem> items;

  AppwriteOrder({
    required this.id,
    this.userId,
    required this.customerEmail,
    required this.recipientName,
    required this.phone,
    required this.streetAddress,
    required this.ward,
    required this.district,
    required this.city,
    required this.shippingAddressFull,
    required this.itemsTotalAmount,
    required this.shippingFee,
    required this.taxAmount,
    required this.discountAmount,
    this.discountCode,
    required this.loyaltyPointsUsed,
    required this.loyaltyDiscountAmount,
    required this.finalTotalAmount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.orderStatus,
    this.notes,
    this.loyaltyPointsAwarded = false, // << Giá trị mặc định
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  factory AppwriteOrder.fromAppwrite(aw_models.Document document, {List<AppwriteOrderItem> orderItems = const []}) {
    final data = document.data;
    return AppwriteOrder(
      id: document.$id,
      userId: data['userId'],
      customerEmail: data['customerEmail'] ?? '',
      recipientName: data['recipientName'] ?? '',
      phone: data['phone'] ?? '',
      streetAddress: data['streetAddress'] ?? '',
      ward: data['ward'] ?? '',
      district: data['district'] ?? '',
      city: data['city'] ?? '',
      shippingAddressFull: data['shippingAddressFull'] ??
          '${data['streetAddress']}, ${data['ward']}, ${data['district']}, ${data['city']}',
      itemsTotalAmount: (data['itemsTotalAmount'] as num?)?.toDouble() ?? 0.0,
      shippingFee: (data['shippingFee'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (data['taxAmount'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (data['discountAmount'] as num?)?.toDouble() ?? 0.0,
      discountCode: data['discountCode'],
      loyaltyPointsUsed: (data['loyaltyPointsUsed'] as num?)?.toInt() ?? 0,
      loyaltyDiscountAmount: (data['loyaltyDiscountAmount'] as num?)?.toDouble() ?? 0.0,
      finalTotalAmount: (data['finalTotalAmount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: data['paymentMethod'] ?? 'N/A',
      paymentStatus: data['paymentStatus'] ?? 'pending',
      orderStatus: data['orderStatus'] ?? 'pending',
      notes: data['notes'],
      loyaltyPointsAwarded: data['loyaltyPointsAwarded'] ?? false, // << LẤY DỮ LIỆU
      createdAt: DateTime.tryParse(document.$createdAt ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(document.$updatedAt ?? '') ?? DateTime.now(),
      items: orderItems,
    );
  }

  factory AppwriteOrder.fromMap({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    required Map<String, dynamic> orderDataMap,
    required List<AppwriteOrderItem> orderItems,
  }) {
    return AppwriteOrder(
      id: id,
      userId: orderDataMap['userId'],
      customerEmail: orderDataMap['customerEmail'] ?? '',
      recipientName: orderDataMap['recipientName'] ?? '',
      phone: orderDataMap['phone'] ?? '',
      streetAddress: orderDataMap['streetAddress'] ?? '',
      ward: orderDataMap['ward'] ?? '',
      district: orderDataMap['district'] ?? '',
      city: orderDataMap['city'] ?? '',
      shippingAddressFull: orderDataMap['shippingAddressFull'] ??
          '${orderDataMap['streetAddress']}, ${orderDataMap['ward']}, ${orderDataMap['district']}, ${orderDataMap['city']}',
      itemsTotalAmount: (orderDataMap['itemsTotalAmount'] as num?)?.toDouble() ?? 0.0,
      shippingFee: (orderDataMap['shippingFee'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (orderDataMap['taxAmount'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (orderDataMap['discountAmount'] as num?)?.toDouble() ?? 0.0,
      discountCode: orderDataMap['discountCode'],
      loyaltyPointsUsed: (orderDataMap['loyaltyPointsUsed'] as num?)?.toInt() ?? 0,
      loyaltyDiscountAmount: (orderDataMap['loyaltyDiscountAmount'] as num?)?.toDouble() ?? 0.0,
      finalTotalAmount: (orderDataMap['finalTotalAmount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: orderDataMap['paymentMethod'] ?? 'N/A',
      paymentStatus: orderDataMap['paymentStatus'] ?? 'pending',
      orderStatus: orderDataMap['orderStatus'] ?? 'pending',
      notes: orderDataMap['notes'],
      loyaltyPointsAwarded: orderDataMap['loyaltyPointsAwarded'] ?? false, // << LẤY DỮ LIỆU
      createdAt: createdAt,
      updatedAt: updatedAt,
      items: orderItems,
    );
  }

  Map<String, dynamic> toMapForEmailFunction() {
    return {
      'id': id.substring(0,8).toUpperCase(),
      'userId': userId,
      'customerEmail': customerEmail,
      'recipientName': recipientName,
      'phone': phone,
      'shippingAddressFull': shippingAddressFull,
      'itemsTotalAmount': itemsTotalAmount,
      'shippingFee': shippingFee,
      'taxAmount': taxAmount,
      'discountAmount': discountAmount,
      'discountCode': discountCode,
      'loyaltyPointsUsed': loyaltyPointsUsed,
      'loyaltyDiscountAmount': loyaltyDiscountAmount,
      'finalTotalAmount': finalTotalAmount,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'orderStatus': orderStatus,
      'notes': notes,
      'loyaltyPointsAwarded': loyaltyPointsAwarded, // << THÊM VÀO
      'createdAt': createdAt.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
}