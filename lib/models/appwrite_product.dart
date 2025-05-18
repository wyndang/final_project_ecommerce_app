// final_project/lib/models/appwrite_product.dart
import 'package:appwrite/models.dart' as aw_models;
import 'dart:developer' as developer; // For logging potential issues

class AppwriteProduct {
  final String id; // Appwrite document $id
  final String appProductId; // ID tùy chỉnh của bạn (attribute 'app_productId')
  final String name;
  final String? imageUrl; // Sẽ lưu File ID từ Appwrite Storage (PRODUCT_IMAGES_BUCKET_ID)
  final List<String> moreImageUrls; // List các File ID
  final double price;
  final String? discountTag; // Ví dụ: "Giảm 20%", "Hot Deal"
  final String categoryId; // ID tùy chỉnh của category (ví dụ: 'laptop', 'pc_components')
  final String? brand;
  final double rating;
  final String? shortDescription;
  final String detailedDescription;
  final bool isNew;
  final bool isBestSeller;

  // Các trường quản lý bởi Admin
  final bool isPromotional;      // true nếu discountPercentage > 0
  final double discountPercentage; // 0-50 (lưu dưới dạng số, ví dụ 20 cho 20%)
  final int inventory;           // Số lượng tồn kho

  final List<String> variants; // Ví dụ: ["Red, S", "Blue, M"]
  final String? productGroupId; // Để nhóm các biến thể của cùng một sản phẩm

  AppwriteProduct({
    required this.id,
    required this.appProductId,
    required this.name,
    this.imageUrl,
    this.moreImageUrls = const [],
    required this.price,
    this.discountTag,
    required this.categoryId,
    this.brand,
    this.rating = 0.0,
    this.shortDescription,
    required this.detailedDescription,
    this.isNew = false,
    this.isBestSeller = false,
    this.isPromotional = false, // Sẽ được tính toán hoặc set bởi admin
    this.discountPercentage = 0.0,
    this.inventory = 0,
    this.variants = const [],
    this.productGroupId,
  });

  factory AppwriteProduct.fromAppwrite(aw_models.Document document) {
    final data = document.data;

    // Helper function to safely parse double
    double parseDouble(dynamic value, {double defaultValue = 0.0}) {
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    // Helper function to safely parse int
    int parseInt(dynamic value, {int defaultValue = 0}) {
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) return int.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    // Ghi log nếu có trường nào đó không đúng kiểu mong đợi hoặc null mà không nên null
    if (data['app_productId'] == null) developer.log("Warning: 'app_productId' is null for document ${document.$id}", name: "AppwriteProductModel");
    if (data['name'] == null) developer.log("Warning: 'name' is null for document ${document.$id}", name: "AppwriteProductModel");
    if (data['price'] == null) developer.log("Warning: 'price' is null for document ${document.$id}", name: "AppwriteProductModel");
    if (data['categoryId'] == null) developer.log("Warning: 'categoryId' is null for document ${document.$id}", name: "AppwriteProductModel");
    if (data['detailedDescription'] == null) developer.log("Warning: 'detailedDescription' is null for document ${document.$id}", name: "AppwriteProductModel");


    return AppwriteProduct(
      id: document.$id,
      appProductId: data['app_productId'] ?? 'N/A_${document.$id.substring(0,5)}',
      name: data['name'] ?? 'Sản phẩm không tên',
      imageUrl: data['imageUrl'],
      moreImageUrls: List<String>.from(data['moreImageUrls'] ?? []),
      price: parseDouble(data['price']),
      discountTag: data['discountTag'],
      categoryId: data['categoryId'] ?? 'unknown',
      brand: data['brand'],
      rating: parseDouble(data['rating']),
      shortDescription: data['shortDescription'],
      detailedDescription: data['detailedDescription'] ?? 'Không có mô tả chi tiết.',
      isNew: data['isNew'] ?? false,
      isBestSeller: data['isBestSeller'] ?? false,
      isPromotional: data['isPromotional'] ?? false,
      discountPercentage: parseDouble(data['discountPercentage']),
      inventory: parseInt(data['inventory']),
      variants: List<String>.from(data['variants'] ?? []),
      productGroupId: data['productGroupId'],
    );
  }

  // Phương thức toMap để dễ dàng chuyển đổi đối tượng thành Map khi tạo/cập nhật document
  Map<String, dynamic> toMap() {
    return {
      'app_productId': appProductId,
      'name': name,
      'imageUrl': imageUrl,
      'moreImageUrls': moreImageUrls,
      'price': price,
      'discountTag': discountTag,
      'categoryId': categoryId,
      'brand': brand,
      'rating': rating,
      'shortDescription': shortDescription,
      'detailedDescription': detailedDescription,
      'isNew': isNew,
      'isBestSeller': isBestSeller,
      'isPromotional': isPromotional, // Sẽ được tính toán lại trong service/provider dựa trên discountPercentage
      'discountPercentage': discountPercentage,
      'inventory': inventory,
      'variants': variants,
      'productGroupId': productGroupId,
    };
  }
}