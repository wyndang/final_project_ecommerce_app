// final_project/lib/features/admin/models/admin_conversation_summary.dart

class AdminConversationSummary {
  final String conversationId;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserAvatarUrl;
  final String lastMessageText;
  final DateTime lastMessageTimestamp;
  final int adminUnreadCount;

  AdminConversationSummary({
    required this.conversationId,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatarUrl,
    required this.lastMessageText,
    required this.lastMessageTimestamp,
    required this.adminUnreadCount,
  });

  factory AdminConversationSummary.fromMap(Map<String, dynamic> map) {
    return AdminConversationSummary(
      conversationId: map['conversationId'] ?? '',
      otherUserId: map['otherUserId'] ?? '',
      otherUserName: map['otherUserName'] ?? 'Unknown User',
      otherUserAvatarUrl: map['otherUserAvatarUrl'],
      lastMessageText: map['lastMessageText'] ?? '',
      lastMessageTimestamp: DateTime.tryParse(map['lastMessageTimestamp'] ?? '') ?? DateTime.now(),
      adminUnreadCount: (map['adminUnreadCount'] as num?)?.toInt() ?? 0,
    );
  }
}