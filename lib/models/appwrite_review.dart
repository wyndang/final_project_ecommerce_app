// lib/models/appwrite_review.dart
import 'package:appwrite/models.dart' as AwModels;

class AppwriteReview {
  final String id; // Appwrite document $id
  final String productId;
  final String userId;
  final String userName;
  final String comment;
  final double? rating;
  final List<String> images;
  final DateTime createdAt;

  AppwriteReview({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.comment,
    this.rating,
    this.images = const [], // <-- THÊM MỚI (với giá trị mặc định)
    required this.createdAt,
  });

  factory AppwriteReview.fromAppwrite(AwModels.Document document) {
    final data = document.data;
    return AppwriteReview(
      id: document.$id,
      productId: data['productId'],
      userId: data['userId'],
      userName: data['userName'],
      comment: data['comment'],
      rating: (data['rating'] as num?)?.toDouble(),
      // <-- THÊM MỚI: Đọc danh sách ảnh từ Appwrite
      // Appwrite trả về List<dynamic>, cần cast sang List<String>
      images: (data['images'] as List<dynamic>?)?.cast<String>() ?? [],
      createdAt: DateTime.tryParse(data['\$createdAt'] ?? document.$createdAt) ?? DateTime.now(),
    );
  }
}