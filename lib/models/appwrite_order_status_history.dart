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
      timestamp: DateTime.tryParse(data['timestamp'] ?? document.$createdAt ?? '') ?? DateTime.now(),
    );
  }

  // --- START: ADDED METHOD ---
  // Factory constructor để tạo từ một Map, hữu ích khi xử lý dữ liệu từ JSON/Cloud Function.
  factory AppwriteOrderStatusHistory.fromMap(Map<String, dynamic> data) {
    return AppwriteOrderStatusHistory(
      id: data['\$id'] ?? '',
      orderId: data['orderId'] ?? '',
      status: data['status'] ?? 'unknown',
      description: data['description'],
      timestamp: DateTime.tryParse(data['timestamp'] ?? data['\$createdAt'] ?? '') ?? DateTime.now(),
    );
  }
  // --- END: ADDED METHOD ---

  String get displayStatus {
    // Chuyển đổi mã trạng thái sang dạng thân thiện với người dùng
    switch (status.toLowerCase()) {
      case 'pending_confirmation':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'processing':
        return 'Processing';
      case 'shipped':
        return 'Shipped';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      case 'pending_payment':
        return 'Pending Payment';
      case 'returned':
        return 'Returned';
      case 'return_pending':
        return 'Return Pending';
      case 'return_approved':
        return 'Return Approved';
      case 'return_rejected':
        return 'Return Rejected';
      case 'return_completed':
        return 'Return Completed';
      default:
        return status;
    }
  }
}