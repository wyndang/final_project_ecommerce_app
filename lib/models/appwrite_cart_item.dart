// lib/models/appwrite_cart_item.dart
import 'package:appwrite/models.dart' as AwModels;
import 'appwrite_product.dart'; // Để có thể chứa product details nếu denormalize

class AppwriteCartItem {
  final String id; // Appwrite document $id của cart item
  final String userId;
  final String productId; // ID của sản phẩm (Appwrite document $id của product)
  int quantity;
  final String? selectedVariant;
  final DateTime addedAt;

  // Tùy chọn: bạn có thể thêm thông tin sản phẩm đã được fetch ở đây
  // AppwriteProduct? productDetails;

  AppwriteCartItem({
    required this.id,
    required this.userId,
    required this.productId,
    required this.quantity,
    this.selectedVariant,
    required this.addedAt,
    // this.productDetails,
  });

  factory AppwriteCartItem.fromAppwrite(AwModels.Document document) {
    final data = document.data;
    return AppwriteCartItem(
      id: document.$id,
      userId: data['userId'],
      productId: data['productId'],
      quantity: data['quantity'] as int,
      selectedVariant: data['selectedVariant'],
      addedAt: DateTime.tryParse(data['addedAt'] ?? document.$createdAt) ?? DateTime.now(),
    );
  }
}