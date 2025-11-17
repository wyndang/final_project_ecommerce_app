// final_project/lib/models/appwrite_order.dart
import 'package:appwrite/models.dart' as aw_models;
import 'package:final_project/models/appwrite_order_item.dart';

import 'package:final_project/models/appwrite_booking.dart';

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
  final bool loyaltyPointsAwarded;
  final DateTime createdAt;
  final DateTime updatedAt;
  List<AppwriteOrderItem> items;
  final String? cancellationReason;
  final String? returnRequestStatus;
  final String? returnRequestReason;
  final String? returnRequestDecisionNotes;

  // START: Tour/Booking specific fields (ADDED)
  final String? tourId;
  final String? tourName;
  final double? price; // Unit Ticket Price (Matches AppwriteBooking.price)
  final int? numberOfPeople;
  final String? bookingDate;
  // END: Tour/Booking specific fields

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
    this.loyaltyPointsAwarded = false,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
    this.cancellationReason,
    this.returnRequestStatus,
    this.returnRequestReason,
    this.returnRequestDecisionNotes,
    // ADDED: Tour/Booking fields in constructor
    this.tourId,
    this.tourName,
    this.price,
    this.numberOfPeople,
    this.bookingDate,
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
      loyaltyPointsAwarded: data['loyaltyPointsAwarded'] ?? false,
      createdAt: DateTime.tryParse(document.$createdAt ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(document.$updatedAt ?? '') ?? DateTime.now(),
      items: orderItems,
      cancellationReason: data['cancellationReason'],
      returnRequestStatus: data['returnRequestStatus'],
      returnRequestReason: data['returnRequestReason'],
      returnRequestDecisionNotes: data['returnRequestDecisionNotes'],
      // ADDED: Tour/Booking field mappings
      tourId: data['tourId'],
      tourName: data['tourName'],
      price: (data['price'] as num?)?.toDouble(),
      numberOfPeople: (data['numberOfPeople'] as num?)?.toInt(),
      bookingDate: data['bookingDate'],
    );
  }

  // --- START: ADDED MISSING METHOD ---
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
      loyaltyPointsAwarded: orderDataMap['loyaltyPointsAwarded'] ?? false,
      createdAt: createdAt,
      updatedAt: updatedAt,
      items: orderItems,
      cancellationReason: orderDataMap['cancellationReason'],
      returnRequestStatus: orderDataMap['returnRequestStatus'],
      returnRequestReason: orderDataMap['returnRequestReason'],
      returnRequestDecisionNotes: orderDataMap['returnRequestDecisionNotes'],
      // ADDED: Tour/Booking field mappings
      tourId: orderDataMap['tourId'],
      tourName: orderDataMap['tourName'],
      price: (orderDataMap['price'] as num?)?.toDouble(),
      numberOfPeople: (orderDataMap['numberOfPeople'] as num?)?.toInt(),
      bookingDate: orderDataMap['bookingDate'],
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
      'loyaltyPointsAwarded': loyaltyPointsAwarded,
      'createdAt': createdAt.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
  factory AppwriteOrder.fromAppwriteBooking(AppwriteBooking booking) {
    return AppwriteOrder(
      id: booking.id,
      userId: booking.userId,
      customerEmail: '',
      recipientName: '',
      phone: '',
      streetAddress: '',
      ward: '',
      district: '',
      city: '',
      shippingAddressFull: 'Booking Detail',
      itemsTotalAmount: booking.totalAmount,
      shippingFee: 0.0,
      taxAmount: 0.0,
      discountAmount: 0.0,
      loyaltyPointsUsed: 0,
      loyaltyDiscountAmount: 0.0,
      finalTotalAmount: booking.totalAmount,
      paymentMethod: 'N/A',
      paymentStatus: 'pending',
      orderStatus: booking.status,
      notes: null,
      loyaltyPointsAwarded: false,
      createdAt: booking.createdAt,
      updatedAt: DateTime.now(),
      items: const [],
      cancellationReason: null,
      returnRequestStatus: null,
      returnRequestReason: null,
      returnRequestDecisionNotes: null,
      // Map các trường Booking
      tourId: booking.tourId,
      tourName: booking.tourName,
      price: booking.price,
      numberOfPeople: booking.numberOfPeople,
      bookingDate: booking.bookingDate,
    );
  }
// --- END: ADDED MISSING METHOD ---
}