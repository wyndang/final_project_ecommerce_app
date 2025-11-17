// lib/models/appwrite_category.dart
import 'package:flutter/material.dart';
import 'package:appwrite/models.dart' as AwModels; // Đổi tên import để tránh trùng lặp

// Helper function để chuyển đổi chuỗi identifier thành IconData
IconData getIconFromString(String? identifier) {
  // Chuyển identifier về chữ thường để dễ so sánh và tránh lỗi do viết hoa/thường
  String lowerIdentifier = identifier?.toLowerCase() ?? '';

  switch (lowerIdentifier) {
  // --- START: CÁC ICON DÀNH CHO TOUR DU LỊCH (TOURISM ICONS) ---

  // 1. Dùng tên Material Icon đầy đủ
    case 'beach_access_outlined':
      return Icons.beach_access_outlined; // Biển & Đảo
    case 'explore_outlined':
      return Icons.explore_outlined; // Khám Phá/Adventure
    case 'flight_outlined':
      return Icons.flight_outlined; // Quốc tế/Máy bay
    case 'museum_outlined':
      return Icons.museum_outlined; // Văn hóa/Lịch sử
    case 'spa_outlined':
      return Icons.spa_outlined; // Sinh thái/Thiên nhiên
    case 'wb_sunny_outlined':
      return Icons.wb_sunny_outlined; // Tour trong ngày/Mùa hè
    case 'hiking_outlined':
      return Icons.hiking_outlined; // Núi rừng/Trekking
    case 'redeem_outlined':
      return Icons.redeem_outlined; // Lễ hội/Ưu đãi

  // 2. Dùng từ khóa ngắn (giúp bạn dễ dàng lưu trong Appwrite hơn)
    case 'beach':
    case 'island': // Đã khắc phục vấn đề "island" của bạn
      return Icons.beach_access_outlined;
    case 'adventure':
    case 'explore':
      return Icons.explore_outlined;
    case 'international':
    case 'flight':
      return Icons.flight_outlined;
    case 'culture':
    case 'history':
      return Icons.museum_outlined;
    case 'nature':
    case 'eco':
      return Icons.spa_outlined;
    case 'mountain':
    case 'trekking':
      return Icons.hiking_outlined;
    case 'holiday':
      return Icons.redeem_outlined;

  // Các icon chung khác
    case 'category_outlined':
      return Icons.category_outlined;
    case 'apps_outlined':
      return Icons.apps_outlined;
    case 'grid_view_rounded':
      return Icons.grid_view_rounded;


  // --- END: CÁC ICON DÀNH CHO TOUR DU LỊCH (TOURISM ICONS) ---

  // Icon mặc định nếu không có case nào khớp
    default:
    // In ra console để bạn biết identifier nào chưa được map
    // Bạn có thể gỡ bỏ dòng print này trong môi trường production
      print("AppwriteCategory: Không tìm thấy icon cho identifier '$identifier', sử dụng icon mặc định (Icons.category).");
      return Icons.category;
  }
}


class AppwriteCategory {
  final String id; // Appwrite document $id
  final String categoryId; // ID tùy chỉnh của bạn (từ attribute 'categoryId')
  final String name;
  final String? iconIdentifier; // String để lưu tên icon (ví dụ: "beach_access_outlined")
  final IconData iconData;     // IconData được map từ iconIdentifier

  AppwriteCategory({
    required this.id,
    required this.categoryId,
    required this.name,
    this.iconIdentifier,
  }) : iconData = getIconFromString(iconIdentifier); // iconData được khởi tạo ở đây

  factory AppwriteCategory.fromAppwrite(AwModels.Document document) {
    final data = document.data;
    // Gán giá trị mặc định hoặc xử lý null cẩn thận hơn
    String docId = document.$id;
    String catId = data['categoryId'] ?? docId; // Nếu categoryId null, dùng tạm docId
    String catName = data['name'] ?? 'Unknown';
    String? iconId = data['iconIdentifier'];

    return AppwriteCategory(
      id: docId,
      categoryId: catId,
      name: catName,
      iconIdentifier: iconId,
    );
  }
}