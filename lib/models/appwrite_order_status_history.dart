// final_project/lib/models/appwrite_order_status_history.dart
import 'package:appwrite/models.dart' as aw_models;

class AppwriteOrderStatusHistory {
  final String id; // Document $id from Appwrite
  final String orderId;
  final String status;
  final String? description;
  final DateTime timestamp;

  AppwriteOrderStatusHistory({
    required this.id,
    required this.orderId,
    required this.status,
    this.description,
    required this.timestamp,
  });

  factory AppwriteOrderStatusHistory.fromAppwrite(aw_models.Document document) {
    final data = document.data;
    return AppwriteOrderStatusHistory(
      id: document.$id,
      orderId: data['orderId'] ?? '',
      status: data['status'] ?? 'unknown',
      description: data['description'],
      timestamp: DateTime.tryParse(data['timestamp'] ?? document.$createdAt) ?? DateTime.now(),
    );
  }

  String get displayStatus {
    // Chuyển đổi mã trạng thái sang dạng thân thiện với người dùng
    switch (status.toLowerCase()) {
      case 'pending_confirmation':
        return 'Chờ xác nhận';
      case 'confirmed':
        return 'Đã xác nhận';
      case 'processing':
        return 'Đang xử lý';
      case 'shipped':
        return 'Đang vận chuyển';
      case 'delivered':
        return 'Đã giao hàng';
      case 'cancelled':
        return 'Đã hủy';
      case 'pending_payment':
        return 'Chờ thanh toán';
      default:
        return status;
    }
  }
}
