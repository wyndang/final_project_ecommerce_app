// final_project/lib/features/admin/screens/support/admin_support_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/chat_provider.dart';
// import 'package:final_project/providers/auth_provider.dart'; // AuthProvider có thể không cần trực tiếp ở đây
import 'package:final_project/features/support/screens/support_chat_screen.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;

class AdminSupportScreen extends StatefulWidget {
  const AdminSupportScreen({super.key});

  @override
  State<AdminSupportScreen> createState() => _AdminSupportScreenState();
}

class _AdminSupportScreenState extends State<AdminSupportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load danh sách hội thoại khi màn hình được khởi tạo
      // refresh = true để luôn lấy dữ liệu mới nhất khi vào màn hình này
      Provider.of<ChatProvider>(context, listen: false).loadAdminConversationsSummary(refresh: true);
    });
  }

  Future<void> _refreshConversations() async {
    await Provider.of<ChatProvider>(context, listen: false).loadAdminConversationsSummary(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      // AppBar có thể được quản lý bởi AdminLayoutScreen, nếu màn hình này là một phần của nó.
      // Nếu đây là màn hình độc lập, bạn có thể thêm AppBar ở đây.
      // appBar: AppBar(title: Text("Hỗ trợ Khách hàng (Admin)")),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 20.0, 16.0, 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                    "Hỗ trợ Khách hàng",
                    style: theme.textTheme.headlineSmall?.copyWith(fontSize: 20)
                ),
                if (chatProvider.adminConversationsSummary.isNotEmpty && !chatProvider.isLoadingAdminConversations)
                  Text(
                      "${chatProvider.adminConversationsSummary.length} cuộc hội thoại",
                      style: theme.textTheme.bodySmall
                  )
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshConversations,
              child: chatProvider.isLoadingAdminConversations && chatProvider.adminConversationsSummary.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : chatProvider.error != null && chatProvider.adminConversationsSummary.isEmpty
                  ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, color: theme.colorScheme.error, size: 40),
                      const SizedBox(height: 10),
                      Text(
                        "Lỗi tải danh sách hội thoại: ${chatProvider.error}",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text("Thử lại"),
                        onPressed: _refreshConversations,
                      )
                    ],
                  ),
                ),
              )
                  : chatProvider.adminConversationsSummary.isEmpty
                  ? const Center(child: Text("Chưa có cuộc hội thoại nào cần hỗ trợ."))
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                itemCount: chatProvider.adminConversationsSummary.length,
                itemBuilder: (ctx, index) {
                  final convo = chatProvider.adminConversationsSummary[index];
                  final String otherUserName = convo['otherUserName'] ?? 'N/A';
                  final String lastMessage = convo['lastMessage'] ?? '';
                  final String timestampStr = convo['lastMessageTimestamp'] ?? '';
                  final String targetUserId = convo['otherUserId'] ?? '';
                  // Sửa lỗi: Chuyển đổi adminUnreadCount sang int một cách an toàn
                  final int adminUnreadCount = (convo['adminUnreadCount'] is int)
                      ? convo['adminUnreadCount']
                      : ((convo['adminUnreadCount'] is String)
                      ? (int.tryParse(convo['adminUnreadCount']) ?? 0)
                      : 0);
                  bool isUnreadByAdmin = adminUnreadCount > 0;


                  String displayTimestamp = '';
                  if (timestampStr.isNotEmpty) {
                    try {
                      final dt = DateTime.tryParse(timestampStr);
                      if (dt != null) {
                        displayTimestamp = DateFormat('dd/MM HH:mm').format(dt.toLocal());
                      }
                    } catch (e) {
                      developer.log("Error parsing timestamp in AdminSupportScreen for convo ${convo['conversationId']}: $timestampStr, error: $e");
                    }
                  }

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    elevation: isUnreadByAdmin ? 3 : 1.5,
                    color: isUnreadByAdmin ? theme.colorScheme.primaryContainer.withOpacity(0.2) : theme.cardTheme.color,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: isUnreadByAdmin
                            ? BorderSide(color: theme.colorScheme.primary, width: 0.8)
                            : BorderSide.none
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        foregroundColor: theme.colorScheme.onSecondaryContainer,
                        child: Text(otherUserName.isNotEmpty ? otherUserName[0].toUpperCase() : "U"),
                      ),
                      title: Text(
                          otherUserName,
                          style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: isUnreadByAdmin ? FontWeight.bold : FontWeight.w500,
                              fontSize: 13.5
                          )
                      ),
                      subtitle: Text(
                          lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: isUnreadByAdmin ? FontWeight.w500 : FontWeight.normal,
                              fontSize: 11,
                              color: isUnreadByAdmin
                                  ? theme.textTheme.bodySmall?.color
                                  : theme.textTheme.bodySmall?.color?.withOpacity(0.7)
                          )
                      ),
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (displayTimestamp.isNotEmpty)
                            Text(
                                displayTimestamp,
                                style: theme.textTheme.labelSmall?.copyWith(fontSize: 9, color: Colors.grey[500])
                            ),
                          if (isUnreadByAdmin)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Badge( // Sử dụng widget Badge
                                label: Text(adminUnreadCount.toString()),
                                backgroundColor: theme.colorScheme.primary,
                                smallSize: 8, // Điều chỉnh kích thước nếu cần
                              ),
                            ),
                        ],
                      ),
                      onTap: () {
                        if (targetUserId.isNotEmpty) {
                          chatProvider.setAdminViewingUserChat(targetUserId);
                          Navigator.of(context).pushNamed(SupportChatScreen.routeName).then((_) {
                            // Sau khi quay lại từ SupportChatScreen,
                            // state isAdminViewingSpecificUserChat đã được reset trong dispose của SupportChatScreen
                            _refreshConversations(); // Load lại để cập nhật unread count
                          });
                        } else {
                          developer.log("Target User ID is empty for conversation: ${convo['conversationId']}", name: "AdminSupportScreen.Error");
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Không thể mở cuộc trò chuyện này, thiếu thông tin người dùng."))
                          );
                        }
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}