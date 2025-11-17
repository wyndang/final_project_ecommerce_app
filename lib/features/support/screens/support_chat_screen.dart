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

  late AuthProvider _authProviderInstance;
  // Define a maximum width for the chat content
  final double _chatContentMaxWidth = 600.0; // You can adjust this value

  @override
  void initState() {
    super.initState();
    _authProviderInstance = Provider.of<AuthProvider>(context, listen: false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);

      if (_authProviderInstance.isLoggedIn && _authProviderInstance.currentUser != null) {
        if (!_authProviderInstance.isAdmin && !chatProvider.isAdminViewingSpecificUserChat) {
          chatProvider.setUserChattingWithAdmin();
        }
        // Ensure a conversation is selected before loading messages
        if (chatProvider.currentConversationIdForDisplay != null &&
            chatProvider.messages.isEmpty &&
            !chatProvider.isLoadingMessages &&
            chatProvider.error == null) {
          chatProvider.loadMessagesForCurrentConversation();
        }
      } else {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
        } else if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(LoginScreen.routeName, (route) => false);
        }
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    // No need for WidgetsBinding.instance.addPostFrameCallback here for dispose logic
    // If ChatProvider needs cleanup based on Admin view, it should handle it internally or via a direct call
    // Example: Provider.of<ChatProvider>(context, listen: false).clearAdminSpecificChatState();
    super.dispose();
  }

  void _sendMessage(ChatProvider chatProvider) {
    if (!mounted) return;
    if (_messageController.text.trim().isEmpty) return;

    chatProvider.sendMessage(textContent: _messageController.text.trim()).then((success) {
      if (success && mounted) {
        _messageController.clear();
        _scrollToBottom();
      }
    });
  }

  Future<void> _sendImage(ChatProvider chatProvider) async {
    if (!mounted) return;
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70, maxHeight: 1024, maxWidth: 1024);
    if (pickedFile != null && mounted) {
      await chatProvider.sendMessage(imageFile: pickedFile).then((success) {
        if(success && mounted) {
          _scrollToBottom();
        }
      });
    }
  }

  void _scrollToBottom() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) { // Ensure this runs after the build
      if (_scrollController.hasClients && _scrollController.position.hasContentDimensions) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final appwriteService = Provider.of<AppwriteService>(context, listen: false);
    final theme = Theme.of(context);
    final currentUserId = _authProviderInstance.currentUser?.$id;

    // Auto-scroll to bottom when new messages arrive or keyboard appears
    // This needs to be managed carefully to avoid scrolling when user manually scrolls up
    // For simplicity, this example focuses on auto-scroll on new message via _sendMessage or _sendImage
    // and initial load. For keyboard, consider using a ScrollController listener based on keyboard visibility.

    if (currentUserId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pushReplacementNamed(LoginScreen.routeName);
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(LoginScreen.routeName, (route) => false);
          }
        }
      });
      return Scaffold(
          backgroundColor: Colors.black, // Ensure black background even on error/redirect
          appBar: AppBar(
              title: const Text("Support"),
              backgroundColor: Colors.black,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.white)
          ),
          body: const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
      );
    }

    String appBarTitle = 'Customer Support';
    if (_authProviderInstance.isAdmin && chatProvider.isAdminViewingSpecificUserChat) {
      final targetId = chatProvider.currentTargetUserIdForAdminChat;
      final userName = chatProvider
          .adminConversationsSummary
          .firstWhere((convo) => convo['otherUserId'] == targetId, orElse: () => {})['otherUserName'] as String?;

      appBarTitle = userName != null && userName.isNotEmpty && userName != targetId
          ? 'Chat with: $userName'
          : (targetId != null && targetId.length > 8
          ? 'Chat with: ...${targetId.substring(targetId.length - 6)}'
          : (targetId != null ? 'Chat with: $targetId' : 'Chat with User'));
    }

    return Scaffold(
      backgroundColor: Colors.black, // <--- BLACK SCREEN BACKGROUND
      appBar: AppBar(
        title: Text(appBarTitle, style: theme.appBarTheme.titleTextStyle?.copyWith(color: Colors.white)),
        backgroundColor: Colors.grey[900], // <--- DARK GRAY APPBAR BACKGROUND
        elevation: 1, //  theme.appBarTheme.elevation,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white), // theme.appBarTheme.iconTheme?.color),
          onPressed: () {
            if (mounted) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: Center( // <--- CENTER THE CHAT FRAME
        child: ConstrainedBox( // <--- LIMIT THE CHAT FRAME WIDTH
          constraints: BoxConstraints(maxWidth: _chatContentMaxWidth),
          child: Container( // <--- CHAT FRAME WITH DARK GRAY BACKGROUND
            color: Colors.grey[900], // Or a dark gray color of your choice, e.g., Color(0xFF1E1E1E)
            child: Column(
              children: [
                Expanded(
                  child: chatProvider.isLoadingMessages && chatProvider.messages.isEmpty
                      ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
                      : chatProvider.error != null && chatProvider.messages.isEmpty
                      ? Center(child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text("Error: ${chatProvider.error}", textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
                  ))
                      : chatProvider.messages.isEmpty
                      ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Text(
                            _authProviderInstance.isAdmin && chatProvider.isAdminViewingSpecificUserChat
                                ? "No messages with this user yet."
                                : "Start the conversation by sending a message.",
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(color: Colors.grey[400]) // Brighter text on dark background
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
                _buildMessageInputField(theme, chatProvider, _authProviderInstance),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ThemeData theme, AppwriteSupportMessage message, bool isMyMessage, AppwriteService service) {
    final alignment = isMyMessage ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    // Adjust bubble color to match the dark gray chat frame
    final bubbleColor = isMyMessage
        ? theme.colorScheme.primary // Keep primary color for own messages
        : Colors.grey[800]; // Lighter dark gray for received messages
    final textColor = Colors.white; // Text always white on these dark backgrounds

    Widget messageContentWidget;
    if (message.messageType == 'image' && message.imageUrl != null && message.imageUrl!.isNotEmpty) {
      bool isFullUrl = message.imageUrl!.startsWith('http://') || message.imageUrl!.startsWith('https://');
      final displayUrl = isFullUrl ? message.imageUrl! : service.getChatImageViewUrl(message.imageUrl!);

      messageContentWidget = Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.6 * (_chatContentMaxWidth / MediaQuery.of(context).size.width).clamp(0.5, 1.0), maxHeight: 200), // Adjust max width based on chat box width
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
                    child: const CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white))
                );
              },
              errorBuilder: (context, error, stackTrace) {
                developer.log("Error loading chat image $displayUrl: $error", name: "ChatScreen.ImageError");
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: Colors.grey[700], // Background for error image
                      borderRadius: BorderRadius.circular(8.0)
                  ),
                  child: Icon(Icons.broken_image, color: Colors.grey[400], size: 50),
                );
              }
          ),
        ),
      );
    } else {
      messageContentWidget = Text(
        message.messageText ?? '',
        style: TextStyle(color: textColor, fontSize: 13.5),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: _chatContentMaxWidth * 0.75), // Limit bubble width based on chat frame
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
                      color: Colors.black.withOpacity(0.25), // Stronger shadow on dark background
                      blurRadius: 2,
                      offset: const Offset(1,1)
                  )
                ]
            ),
            child: messageContentWidget,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 3.0, right: 5.0, left: 5.0),
            child: Text(
              DateFormat('HH:mm').format(message.timestamp.toLocal()),
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 9.5, color: Colors.grey[500]), // Brighter timestamp
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMessageInputField(ThemeData theme, ChatProvider chatProvider, AuthProvider authProvider) {
    // Background color for input field, matching the dark gray chat frame
    final inputFillColor = Colors.grey[800]; // Or another dark gray color
    bool canSendMessage = !(authProvider.isAdmin && !chatProvider.isAdminViewingSpecificUserChat);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: Colors.grey[900], // Background of input bar
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -1), // Light shadow upwards
            blurRadius: 3,
            color: Colors.black.withOpacity(0.3),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.photo_camera_outlined, color: canSendMessage ? Colors.grey[400] : Colors.grey[600]),
              onPressed: canSendMessage ? () => _sendImage(chatProvider) : null,
              tooltip: "Send Image",
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                style: TextStyle(fontSize: 14, color: canSendMessage ? Colors.white : Colors.grey[500]),
                decoration: InputDecoration(
                  hintText: canSendMessage ? 'Enter message...' : 'Select a conversation to message',
                  hintStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25.0),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: canSendMessage ? inputFillColor : Colors.grey[700],
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  isDense: true,
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: canSendMessage ? (_) => _sendMessage(chatProvider) : null,
                minLines: 1,
                maxLines: 4,
                enabled: canSendMessage,
              ),
            ),
            const SizedBox(width: 6),
            Material(
              color: canSendMessage ? theme.colorScheme.primary : Colors.grey[700],
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: canSendMessage ? () => _sendMessage(chatProvider) : null,
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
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