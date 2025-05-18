// final_project/lib/models/appwrite_coupon.dart
import 'package:appwrite/models.dart' as aw_models;
import 'package:intl/intl.dart';

class AppwriteCoupon {
  final String id; // Appwrite document $id
  final String code;
  final String? description;
  final String type; // "fixed_amount" or "percentage"
  final double value; // Discount amount or percentage
  final double? minOrderValue;
  final double? maxDiscountValue;
  final DateTime? startDate;
  final DateTime? expiryDate;
  final int? usageLimitPerUser;
  final int usageLimitTotal; // This is what was 'maxUses'
  int currentUsageTotal;   // This is what was 'timesUsed'
  final bool isActive;
  final List<String> applicableProductIds;
  final List<String> applicableCategoryIds;
  final DateTime createdAt;
  final List<String> appliedToOrders; // Your custom field for tracking orders

  // Getter aliases for backward compatibility with your UI/Provider code
  int get timesUsed => currentUsageTotal;
  set timesUsed(int value) => currentUsageTotal = value; // If you need to set it directly

  int get maxUses => usageLimitTotal;
  // 'maxUses' is usually defined at creation and not changed, so no setter unless needed.


  AppwriteCoupon({
    required this.id,
    required this.code,
    this.description,
    required this.type,
    required this.value,
    this.minOrderValue,
    this.maxDiscountValue,
    this.startDate,
    this.expiryDate,
    this.usageLimitPerUser,
    required this.usageLimitTotal, // Corresponds to maxUses
    this.currentUsageTotal = 0,   // Corresponds to timesUsed
    required this.isActive,
    this.applicableProductIds = const [],
    this.applicableCategoryIds = const [],
    required this.createdAt,
    this.appliedToOrders = const [],
  });

  factory AppwriteCoupon.fromAppwrite(aw_models.Document document) {
    final data = document.data;
    return AppwriteCoupon(
      id: document.$id,
      code: data['code'] ?? '',
      description: data['description'],
      type: data['type'] ?? 'fixed_amount',
      value: (data['value'] as num?)?.toDouble() ?? 0.0,
      minOrderValue: (data['minOrderValue'] as num?)?.toDouble(),
      maxDiscountValue: (data['maxDiscountValue'] as num?)?.toDouble(),
      startDate: data['startDate'] != null ? DateTime.tryParse(data['startDate']) : null,
      expiryDate: data['expiryDate'] != null ? DateTime.tryParse(data['expiryDate']) : null,
      usageLimitPerUser: (data['usageLimitPerUser'] as num?)?.toInt(),
      usageLimitTotal: (data['usageLimitTotal'] as num?)?.toInt() ?? 1, // from your screenshot
      currentUsageTotal: (data['currentUsageTotal'] as num?)?.toInt() ?? 0, // from your screenshot
      isActive: data['isActive'] ?? false,
      applicableProductIds: List<String>.from(data['applicableProductIds'] ?? []),
      applicableCategoryIds: List<String>.from(data['applicableCategoryIds'] ?? []),
      createdAt: DateTime.tryParse(document.$createdAt ?? '') ?? DateTime.now(),
      appliedToOrders: List<String>.from(data['appliedToOrders'] ?? []),
    );
  }

  Map<String, dynamic> toJsonForCreate() {
    // This map should match your Appwrite collection attributes
    return {
      'code': code,
      if (description != null) 'description': description,
      'type': type,
      'value': value,
      if (minOrderValue != null) 'minOrderValue': minOrderValue,
      if (maxDiscountValue != null) 'maxDiscountValue': maxDiscountValue,
      if (startDate != null) 'startDate': startDate!.toIso8601String(),
      if (expiryDate != null) 'expiryDate': expiryDate!.toIso8601String(),
      if (usageLimitPerUser != null) 'usageLimitPerUser': usageLimitPerUser,
      'usageLimitTotal': usageLimitTotal,
      'currentUsageTotal': currentUsageTotal,
      'isActive': isActive,
      'applicableProductIds': applicableProductIds,
      'applicableCategoryIds': applicableCategoryIds,
      'appliedToOrders': appliedToOrders,
    };
  }

  String get valueFormatted {
    if (type == 'fixed_amount') {
      return NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0).format(value);
    } else if (type == 'percentage') {
      return '${NumberFormat.decimalPattern('vi_VN').format(value)}%';
    }
    return value.toString();
  }
  String get createdAtFormatted => DateFormat('dd/MM/yyyy HH:mm').format(createdAt);

  // Updated to use the correct field names from Appwrite attributes
  bool get isStillValid => isActive &&
      (expiryDate == null || expiryDate!.isAfter(DateTime.now())) &&
      currentUsageTotal < usageLimitTotal;
}