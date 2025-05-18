// final_project/lib/features/support/screens/support_chat_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/features/auth/screens/login_screen.dart';
import 'package:final_project/providers/chat_provider.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:final_project/models/appwrite_support_message.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;

class SupportChatScreen extends StatefulWidget {
  static const String routeName = '/support-chat';
  const SupportChatScreen({super.key});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);

      if (authProvider.isLoggedIn && authProvider.currentUser != null) {
        if (authProvider.isAdmin && chatProvider.isAdminViewingSpecificUserChat) {
          if (chatProvider.messages.isEmpty && !chatProvider.isLoadingMessages && chatProvider.error == null){
            chatProvider.loadMessagesForCurrentConversation();
          }
        } else if (!authProvider.isAdmin) {
          chatProvider.setUserChattingWithAdmin();
        }
        if (chatProvider.currentConversationIdForDisplay != null &&
            chatProvider.messages.isEmpty &&
            !chatProvider.isLoadingMessages &&
            chatProvider.error == null) {
          chatProvider.loadMessagesForCurrentConversation();
        }
      } else {
        // Nếu chưa đăng nhập, điều hướng về login
        Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAdmin) {
        Provider.of<ChatProvider>(context, listen: false).setUserChattingWithAdmin();
      }
    });
    super.dispose();
  }

  void _sendMessage(ChatProvider chatProvider) {
    if (!mounted) return;
    if (_messageController.text.trim().isEmpty) return;

    chatProvider.sendMessage(textContent: _messageController.text.trim()).then((success) {
      if (success && mounted) {
        _messageController.clear();
      }
    });
  }

  Future<void> _sendImage(ChatProvider chatProvider) async {
    if (!mounted) return;
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70, maxHeight: 1024, maxWidth: 1024);
    if (pickedFile != null && mounted) {
      await chatProvider.sendMessage(imageFile: pickedFile);
    }
  }

  void _scrollToBottom() {
    if (!mounted) return;
    if (_scrollController.hasClients && _scrollController.position.hasContentDimensions) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients && _scrollController.position.hasContentDimensions) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final theme = Theme.of(context);
    final currentUserId = authProvider.currentUser?.$id;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (chatProvider.messages.isNotEmpty && mounted) {
        _scrollToBottom();
      }
    });

    if (currentUserId == null) {
      // Đã xử lý trong initState, nhưng để chắc chắn
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        }
      });
      return Scaffold(appBar: AppBar(title: const Text("Hỗ trợ")), body: const Center(child: CircularProgressIndicator()));
    }

    String appBarTitle = 'Hỗ trợ Khách hàng';
    if (authProvider.isAdmin && chatProvider.isAdminViewingSpecificUserChat) {
      final targetId = chatProvider.currentTargetUserIdForAdminChat;
      final userName = Provider.of<ChatProvider>(context, listen: false)
          .adminConversationsSummary
          .firstWhere((convo) => convo['otherUserId'] == targetId, orElse: () => {})['otherUserName'] as String?;

      appBarTitle = userName != null && userName.isNotEmpty && userName != targetId
          ? 'Chat với: $userName'
          : (targetId != null && targetId.length > 8
          ? 'Chat với: ...${targetId.substring(targetId.length - 6)}'
          : (targetId != null ? 'Chat với: $targetId' : 'Chat với User'));
    }


    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle, style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: theme.appBarTheme.elevation,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.appBarTheme.iconTheme?.color),
          onPressed: () {
            if (mounted) {
              if (authProvider.isAdmin && chatProvider.isAdminViewingSpecificUserChat) {
                chatProvider.setUserChattingWithAdmin();
              }
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: chatProvider.isLoadingMessages && chatProvider.messages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : chatProvider.error != null && chatProvider.messages.isEmpty
                ? Center(child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text("Lỗi: ${chatProvider.error}", textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
            ))
                : chatProvider.messages.isEmpty
                ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                      authProvider.isAdmin && chatProvider.isAdminViewingSpecificUserChat
                          ? "Chưa có tin nhắn nào với người dùng này."
                          : "Bắt đầu cuộc trò chuyện bằng cách gửi tin nhắn.",
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withAlpha(150))
                  ),
                )
            )
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(10.0),
              itemCount: chatProvider.messages.length,
              itemBuilder: (ctx, index) {
                final message = chatProvider.messages[index];
                final bool isMyMessage = message.senderId == currentUserId;
                return _buildMessageBubble(theme, message, isMyMessage, appwriteService);
              },
            ),
          ),
          _buildMessageInputField(theme, chatProvider),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ThemeData theme, AppwriteSupportMessage message, bool isMyMessage, AppwriteService service) {
    final alignment = isMyMessage ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubbleColor = isMyMessage
        ? theme.colorScheme.primary.withAlpha((0.85 * 255).round())
        : (theme.cardTheme.color ?? theme.colorScheme.surfaceContainerHighest);
    final textColor = isMyMessage ? theme.colorScheme.onPrimary : (theme.brightness == Brightness.dark ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant);

    Widget messageContentWidget;
    if (message.messageType == 'image' && message.imageUrl != null && message.imageUrl!.isNotEmpty) {
      bool isFullUrl = message.imageUrl!.startsWith('http://') || message.imageUrl!.startsWith('https://');
      final displayUrl = isFullUrl ? message.imageUrl! : service.getChatImageViewUrl(message.imageUrl!);

      messageContentWidget = Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.6, maxHeight: 200),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: Image.network(
              displayUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                    height: 100,
                    width: 100,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(strokeWidth: 2)
                );
              },
              errorBuilder: (context, error, stackTrace) {
                developer.log("Error loading chat image $displayUrl: $error", name: "ChatScreen.ImageError");
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(8.0)
                  ),
                  child: Icon(Icons.broken_image, color: Colors.grey[600], size: 50),
                );
              }
          ),
        ),
      );
    } else {
      // SỬA Ở ĐÂY: message.messageContent -> message.messageText
      messageContentWidget = Text(
        message.messageText ?? '', // Sử dụng messageText
        style: TextStyle(color: textColor, fontSize: 13.5),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(12),
                  topRight: const Radius.circular(12),
                  bottomLeft: isMyMessage ? const Radius.circular(12) : const Radius.circular(0),
                  bottomRight: isMyMessage ? const Radius.circular(0) : const Radius.circular(12),
                ),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 3,
                      offset: const Offset(1,1)
                  )
                ]
            ),
            child: messageContentWidget,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2.0, right: 5.0, left: 5.0),
            child: Text(
              DateFormat('HH:mm').format(message.timestamp.toLocal()),
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 9.5, color: Colors.grey[600]),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMessageInputField(ThemeData theme, ChatProvider chatProvider) {
    final fillColor = (theme.cardTheme.color ?? theme.colorScheme.surface).withAlpha((0.7 * 255).round());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -2),
            blurRadius: 4,
            color: Colors.black.withOpacity(0.08),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.photo_camera_outlined, color: theme.iconTheme.color?.withAlpha((0.8*255).round())),
              onPressed: () => _sendImage(chatProvider),
              tooltip: "Gửi ảnh",
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                style: TextStyle(fontSize: 14, color: theme.textTheme.bodyLarge?.color),
                decoration: InputDecoration(
                  hintText: 'Nhập tin nhắn...',
                  hintStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25.0),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: fillColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  isDense: true,
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(chatProvider),
                minLines: 1,
                maxLines: 4,
              ),
            ),
            const SizedBox(width: 6),
            Material(
              color: theme.colorScheme.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _sendMessage(chatProvider),
                child: const Padding(
                  padding: EdgeInsets.all(10.0),
                  child: Icon(Icons.send_rounded, color: Colors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
