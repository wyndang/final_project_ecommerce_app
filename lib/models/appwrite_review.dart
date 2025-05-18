// lib/models/appwrite_review.dart
import 'package:appwrite/models.dart' as AwModels;

class AppwriteReview {
  final String id; // Appwrite document $id
  final String productId;
  final String userId;
  final String userName;
  final String comment;
  final double? rating;
  final DateTime createdAt;

  AppwriteReview({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.comment,
    this.rating,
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
      createdAt: DateTime.tryParse(data['\$createdAt'] ?? document.$createdAt) ?? DateTime.now(),
    );
  }
}