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

  AppwriteOrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.productName,
    this.productImageUrl,
    required this.quantity,
    required this.priceAtPurchase,
    this.selectedVariant,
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
    );
  }

  factory AppwriteOrderItem.fromMap(String docId, String ordId, Map<String, dynamic> map) {
    return AppwriteOrderItem(
      id: docId,
      orderId: ordId,
      productId: map['productId'],
      productName: map['productName'] ?? 'N/A',
      productImageUrl: map['productImageUrl'],
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      priceAtPurchase: (map['priceAtPurchase'] as num?)?.toDouble() ?? 0.0,
      selectedVariant: map['selectedVariant'],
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
}