// final_project/lib/models/appwrite_order_item.dart
import 'package:appwrite/models.dart' as aw_models;

class AppwriteOrderItem {
  final String id; // Document $id from Appwrite
  final String orderId;
  final String productId;
  final String productName;
  final String? productImageUrl;
  final int quantity;
  final double priceAtPurchase;
  final String? selectedVariant;
  final bool isReviewed;

  AppwriteOrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.productName,
    this.productImageUrl,
    required this.quantity,
    required this.priceAtPurchase,
    this.selectedVariant,
    this.isReviewed = false,
  });

  factory AppwriteOrderItem.fromAppwrite(aw_models.Document document) {
    final data = document.data;
    return AppwriteOrderItem(
      id: document.$id,
      orderId: data['orderId'] ?? '',
      productId: data['productId'] ?? '',
      productName: data['productName'] ?? 'N/A',
      productImageUrl: data['productImageUrl'],
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      priceAtPurchase: (data['priceAtPurchase'] as num?)?.toDouble() ?? 0.0,
      selectedVariant: data['selectedVariant'],
      isReviewed: data['isReviewed'] ?? false,
    );
  }

  factory AppwriteOrderItem.fromMap(String docId, String ordId, Map<String, dynamic> map) {
    return AppwriteOrderItem(
      id: docId,
      orderId: ordId,
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? 'N/A',
      productImageUrl: map['productImageUrl'],
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      priceAtPurchase: (map['priceAtPurchase'] as num?)?.toDouble() ?? 0.0,
      selectedVariant: map['selectedVariant'],
      isReviewed: map['isReviewed'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productName': productName,
      'productImageUrl': productImageUrl,
      'quantity': quantity,
      'priceAtPurchase': priceAtPurchase,
      'selectedVariant': selectedVariant,
    };
  }

  // === SỬA LỖI: THÊM HÀM NÀY ===
  factory AppwriteOrderItem.fromMapForGuest(Map<String, dynamic> map, {required String orderId}) {
    return AppwriteOrderItem(
      // Dùng productId làm ID tạm thời cho guest item, vì nó không có $id
      id: map['productId'] ?? 'guest_item_${DateTime.now().millisecondsSinceEpoch}',
      orderId: orderId,
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? 'N/A',
      productImageUrl: map['productImageUrl'],
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      priceAtPurchase: (map['priceAtPurchase'] as num?)?.toDouble() ?? 0.0,
      selectedVariant: map['selectedVariant'],
      isReviewed: map['isReviewed'] ?? false,
    );
  }
  // === KẾT THÚC HÀM MỚI ===

  // =======================================================================
  // === START: ADDED `copyWith` METHOD TO FIX THE ERROR ===================
  // =======================================================================

  /// Creates a new AppwriteOrderItem instance with updated properties.
  AppwriteOrderItem copyWith({
    String? id,
    String? orderId,
    String? productId,
    String? productName,
    String? productImageUrl,
    int? quantity,
    double? priceAtPurchase,
    String? selectedVariant,
    bool? isReviewed,
  }) {
    return AppwriteOrderItem(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productImageUrl: productImageUrl ?? this.productImageUrl,
      quantity: quantity ?? this.quantity,
      priceAtPurchase: priceAtPurchase ?? this.priceAtPurchase,
      selectedVariant: selectedVariant ?? this.selectedVariant,
      isReviewed: isReviewed ?? this.isReviewed,
    );
  }

// =======================================================================
// === END: ADDED `copyWith` METHOD ======================================
// =======================================================================
}