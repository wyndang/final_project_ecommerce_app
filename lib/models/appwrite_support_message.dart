// final_project/lib/models/appwrite_support_message.dart
import 'package:appwrite/models.dart' as aw_models;
import 'package:flutter/foundation.dart'; // For kDebugMode or developer.log

class AppwriteSupportMessage {
  final String id; // Document $id
  // Sử dụng conversationId làm key chính để nhóm tin nhắn
  final String conversationId;
  final String senderId;
  final String receiverId; // Thêm receiverId để biết ai là người nhận
  final String? senderName; // Tên người gửi (từ schema của bạn)
  final bool? isSentByAdmin; // (từ schema của bạn)
  final String? messageText; // Nội dung text (từ schema của bạn là messageText)
  final String? imageUrl;    // File ID hoặc URL của ảnh (từ schema của bạn)
  final DateTime timestamp;  // (từ schema của bạn)
  final bool? isReadByAdmin; // (từ schema của bạn)
  final bool? isReadByUser;  // (từ schema của bạn)

  // messageType được suy ra từ messageText và imageUrl
  final String messageType;

  AppwriteSupportMessage({
    required this.id,
    required this.conversationId, // Đổi threadId thành conversationId cho nhất quán
    required this.senderId,
    required this.receiverId, // Thêm receiverId
    this.senderName,
    this.isSentByAdmin,
    this.messageText,
    this.imageUrl,
    required this.timestamp,
    this.isReadByAdmin,
    this.isReadByUser,
    required this.messageType,
  });

  factory AppwriteSupportMessage.fromAppwrite(aw_models.Document document) {
    final data = document.data;
    String determinedMessageType = 'text'; // Mặc định là text

    // Kiểm tra xem có imageUrl không để xác định messageType
    // Ưu tiên messageType từ server nếu có, nếu không thì suy luận
    if (data['messageType'] != null && (data['messageType'] as String).isNotEmpty) {
      determinedMessageType = data['messageType'];
    } else if (data['imageUrl'] != null && (data['imageUrl'] as String).isNotEmpty) {
      determinedMessageType = 'image';
    }

    // if (kDebugMode) {
    //   print("Parsing AppwriteSupportMessage Document ID: ${document.$id}");
    //   data.forEach((key, value) {
    //     print("  $key: $value (Type: ${value.runtimeType})");
    //   });
    // }

    return AppwriteSupportMessage(
      id: document.$id,
      // QUAN TRỌNG: Đảm bảo key 'conversationId' khớp với schema của bạn trên Appwrite
      // Hoặc dùng 'threadId' nếu bạn đã đặt tên như vậy trong schema
      conversationId: data['conversationId'] ?? data['threadId'] ?? '',
      senderId: data['senderId'] ?? '',
      receiverId: data['receiverId'] ?? '', // Lấy receiverId
      senderName: data['senderName'],
      isSentByAdmin: data['isSentByAdmin'] as bool?,
      messageText: data['messageText'], // Khớp với schema
      imageUrl: data['imageUrl'],
      timestamp: DateTime.tryParse(data['timestamp'] ?? document.$createdAt ?? DateTime.now().toIso8601String()) ?? DateTime.now(),
      isReadByAdmin: data['isReadByAdmin'] as bool?,
      isReadByUser: data['isReadByUser'] as bool?,
      messageType: determinedMessageType,
    );
  }
}
