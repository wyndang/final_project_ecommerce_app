// lib/models/appwrite_category.dart
import 'package:flutter/material.dart';
import 'package:appwrite/models.dart' as AwModels; // Đổi tên import để tránh trùng lặp

// Helper function để chuyển đổi chuỗi identifier thành IconData
IconData getIconFromString(String? identifier) {
  // Chuyển identifier về chữ thường để dễ so sánh và tránh lỗi do viết hoa/thường
  String lowerIdentifier = identifier?.toLowerCase() ?? '';

  switch (lowerIdentifier) {
  // Các Material Icons chuẩn (ví dụ)
    case 'laptop_chromebook_outlined':
      return Icons.laptop_chromebook_outlined;
    case 'desktop_windows_outlined':
      return Icons.desktop_windows_outlined;
    case 'memory_outlined':
      return Icons.memory_outlined;
    case 'developer_board_outlined':
      return Icons.developer_board_outlined;
    case 'sd_storage_outlined':
      return Icons.sd_storage_outlined;
    case 'storage_outlined':
      return Icons.storage_outlined;
    case 'phone_iphone_outlined':
      return Icons.phone_iphone_outlined;
    case 'watch_outlined':
      return Icons.watch_outlined;
    case 'headphones_outlined':
      return Icons.headphones_outlined;
    case 'mouse_outlined':
      return Icons.mouse_outlined;
    case 'keyboard_outlined':
      return Icons.keyboard_outlined;
    case 'router_outlined':
      return Icons.router_outlined;
    case 'cable_outlined':
      return Icons.cable_outlined;
    case 'build_circle_outlined':
      return Icons.build_circle_outlined;
    case 'apps_outlined': // Có thể dùng cho "Phụ kiện" hoặc một icon chung
      return Icons.apps_outlined;
    case 'grid_view_rounded': // Giống với apps_outlined nhưng có bo góc
      return Icons.grid_view_rounded;
    case 'category_outlined': // Icon category với viền
      return Icons.category_outlined;


  // Map các giá trị bạn có thể đang lưu trong DB (dựa trên hình ảnh)
  // Quan trọng: Đảm bảo các chuỗi này khớp với những gì bạn lưu trong 'iconIdentifier' trên Appwrite
    case 'accessories': // Nếu bạn lưu "accessories" cho Phụ kiện
      return Icons.widgets_outlined; // Hoặc Icons.apps_outlined hoặc Icons.category như mặc định
    case 'laptop': // Nếu bạn lưu "laptop"
      return Icons.laptop_chromebook_outlined;
    case 'monitors': // Nếu bạn lưu "monitors"
      return Icons.desktop_windows_outlined;
    case 'phone': // Nếu bạn lưu "phone"
      return Icons.phone_iphone_outlined;
    case 'smartwatch': // Nếu bạn lưu "smartwatch"
      return Icons.watch_outlined;
  // case 'storage': // Đã có 'storage_outlined' ở trên, nếu bạn lưu 'storage' thì thêm case này
  //   return Icons.storage_outlined;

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
  final String? iconIdentifier; // String để lưu tên icon (ví dụ: "laptop_chromebook_outlined")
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
    String catName = data['name'] ?? 'Chưa có tên';
    String? iconId = data['iconIdentifier'];

    return AppwriteCategory(
      id: docId,
      categoryId: catId,
      name: catName,
      iconIdentifier: iconId,
    );
  }
}