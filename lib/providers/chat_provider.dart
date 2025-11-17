// final_project/lib/providers/chat_provider.dart
import 'package:flutter/material.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_support_message.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:developer' as developer;
import 'package:appwrite/appwrite.dart' as aw;
import 'package:appwrite/models.dart' as aw_models; // For aw_models.Document
import 'dart:convert';

// Import constants used in this file
import 'package:final_project/main.dart' show SUPPORT_MESSAGES_COLLECTION_ID, APPWRITE_DATABASE_ID;


const String SPECIFIC_ADMIN_USER_ID = "682600e02e725e694e8b"; // Make sure this is correct

class ChatProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  final AuthProvider _authProvider;

  List<AppwriteSupportMessage> _messages = [];
  bool _isLoadingMessages = false;
  String? _error;

  String? _currentConversationId;
  String? _targetUserIdForAdminChat;
  bool _isAdminViewingSpecificUserChat = false;

  List<Map<String, dynamic>> _adminConversationsSummary = [];
  bool _isLoadingAdminConversations = false;

  List<AppwriteSupportMessage> get messages => _messages;
  bool get isLoadingMessages => _isLoadingMessages;
  String? get error => _error;
  String? get currentConversationIdForDisplay => _currentConversationId;
  bool get isAdminViewingSpecificUserChat => _isAdminViewingSpecificUserChat;
  String? get currentTargetUserIdForAdminChat => _targetUserIdForAdminChat;

  List<Map<String, dynamic>> get adminConversationsSummary => _adminConversationsSummary;
  bool get isLoadingAdminConversations => _isLoadingAdminConversations;

  ChatProvider({required AppwriteService appwriteService, required AuthProvider authProvider})
      : _appwriteService = appwriteService,
        _authProvider = authProvider;

  String _getErrorMessage(dynamic e) {
    if (e is aw.AppwriteException) {
      return e.message ?? e.response?.toString() ?? e.toString();
    }
    return e.toString();
  }

  String _generateConversationId(String userId1, String userId2) {
    List<String> ids = [userId1, userId2];
    ids.sort();
    return ids.join('_');
  }

  void setAdminViewingUserChat(String targetUserId) {
    if (!_authProvider.isAdmin || _authProvider.currentUser == null) return;

    _targetUserIdForAdminChat = targetUserId;
    _isAdminViewingSpecificUserChat = true;
    _currentConversationId = _generateConversationId(_authProvider.currentUser!.$id, targetUserId);

    _messages = [];
    notifyListeners();
    loadMessagesForCurrentConversation();
    developer.log("Admin is viewing chat with user: $targetUserId. Conversation ID: $_currentConversationId", name: "ChatProvider.AdminView");
  }

  void setUserChattingWithAdmin() {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return;

    _targetUserIdForAdminChat = null;
    _isAdminViewingSpecificUserChat = false;
    _currentConversationId = _generateConversationId(_authProvider.currentUser!.$id, SPECIFIC_ADMIN_USER_ID);

    if (!_authProvider.isAdmin) {
      _messages = [];
      loadMessagesForCurrentConversation();
    } else {
      // If admin is switching back to general view, clear messages,
      // but don't load unless they select a conversation from summary.
      _messages = [];
      notifyListeners();
    }
    developer.log("User/Admin set to general chat. Conversation ID: $_currentConversationId. Is Admin Viewing Specific: $_isAdminViewingSpecificUserChat", name: "ChatProvider.GeneralView");
  }

  Future<void> loadMessagesForCurrentConversation() async {
    if (_currentConversationId == null) {
      _error = "Chưa chọn cuộc trò chuyện.";
      _isLoadingMessages = false;
      notifyListeners();
      developer.log("loadMessagesForCurrentConversation: _currentConversationId is null", name: "ChatProvider.Warning");
      return;
    }
    _isLoadingMessages = true;
    _error = null;
    notifyListeners();

    developer.log("Loading messages for conversation: $_currentConversationId via CF", name: "ChatProvider.LoadMessages");

    try {
      final execution = await _appwriteService.callCloudFunction(
          AppwriteService.YOUR_CONSOLIDATED_FUNCTION_ID, // Use the constant from AppwriteService
          'chat_getMessages',
          {'conversationId': _currentConversationId!, 'limit': 100, 'offset': 0}
      );

      // Check execution status first
      if (execution.status == 'failed') {
        throw Exception('Cloud function execution failed: ${execution.errors.isNotEmpty ? execution.errors : execution.responseBody}');
      }

      final responseBody = jsonDecode(execution.responseBody);

      if (responseBody['success'] == true && responseBody['data'] != null && responseBody['data']['messages'] != null) {
        final messageDocsData = List<Map<String, dynamic>>.from(responseBody['data']['messages']);
        _messages = messageDocsData.map((data) {
          // Recreate Document object from Map
          final doc = aw_models.Document( // Use aw_models.Document
            $id: data['\$id'] ?? 'temp_id_${DateTime.now().millisecondsSinceEpoch}',
            $collectionId: data['\$collectionId'] ?? SUPPORT_MESSAGES_COLLECTION_ID,
            $databaseId: data['\$databaseId'] ?? APPWRITE_DATABASE_ID,
            $createdAt: data['\$createdAt'] ?? (data['timestamp'] ?? DateTime.now().toIso8601String()),
            $updatedAt: data['\$updatedAt'] ?? (data['timestamp'] ?? DateTime.now().toIso8601String()),
            $permissions: List<String>.from(data['\$permissions'] ?? []),
            data: data,
          );
          return AppwriteSupportMessage.fromAppwrite(doc);
        }).toList();
        _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        developer.log("Loaded ${_messages.length} messages for conversation: $_currentConversationId via CF", name: "ChatProvider.LoadMessages");

        if (_authProvider.isAdmin && _isAdminViewingSpecificUserChat) {
          await _appwriteService.markConversationAsReadByAdmin(_currentConversationId!);
          await loadAdminConversationsSummary(refresh: true);
        }
      } else {
        throw Exception(responseBody['error'] ?? 'Failed to load messages from CF (data structure error)');
      }
    } catch (e) {
      _error = "Lỗi tải tin nhắn (CF): ${_getErrorMessage(e)}";
      developer.log(_error!, name: "ChatProvider.loadMessages.Error");
    }
    _isLoadingMessages = false;
    notifyListeners();
  }

  Future<bool> sendMessage({String? textContent, XFile? imageFile}) async {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) {
      _error = "Không thể gửi tin nhắn. Người dùng chưa đăng nhập.";
      notifyListeners();
      return false;
    }

    if (_authProvider.isAdmin && !_isAdminViewingSpecificUserChat) {
      _error = "Vui lòng chọn một cuộc trò chuyện cụ thể để gửi tin nhắn.";
      notifyListeners();
      developer.log("sendMessage: Admin attempted to send message without specific target.", name: "ChatProvider.Error.NoTarget");
      return false;
    }

    String currentSenderId = _authProvider.currentUser!.$id;
    String currentReceiverId;
    String? effectiveConversationId = _currentConversationId;

    if (_authProvider.isAdmin && _isAdminViewingSpecificUserChat && _targetUserIdForAdminChat != null) {
      currentReceiverId = _targetUserIdForAdminChat!;
      if (effectiveConversationId == null) {
        effectiveConversationId = _generateConversationId(currentSenderId, currentReceiverId);
      }
    } else if (!_authProvider.isAdmin) {
      currentReceiverId = SPECIFIC_ADMIN_USER_ID; // From AppwriteService or constants
      if (effectiveConversationId == null) {
        effectiveConversationId = _generateConversationId(currentSenderId, currentReceiverId);
      }
    } else {
      _error = "Không xác định được người nhận hoặc cuộc hội thoại.";
      notifyListeners();
      developer.log("sendMessage: Critical error - Cannot determine receiver/conversation.", name: "ChatProvider.Error.Critical");
      return false;
    }

    if ((textContent == null || textContent.trim().isEmpty) && imageFile == null) {
      _error = "Nội dung tin nhắn hoặc hình ảnh không được để trống.";
      notifyListeners(); // Notify to show error if needed
      return false;
    }

    _error = null;
    String messageType = (imageFile != null) ? 'image' : 'text';
    String? uploadedImageFileId;
    String? currentSenderName = _authProvider.currentUser!.name.isNotEmpty
        ? _authProvider.currentUser!.name
        : "User";

    try {
      if (imageFile != null) {
        final uploadedFile = await _appwriteService.uploadChatImage(imageFile);
        uploadedImageFileId = uploadedFile.$id;
        developer.log("Image uploaded for chat: $uploadedImageFileId", name: "ChatProvider.SendImage");
      }

      final Map<String, dynamic> payload = {
        'senderId': currentSenderId,
        'receiverId': currentReceiverId,
        'conversationId': effectiveConversationId!,
        'messageContent': (messageType == 'text' && textContent != null) ? textContent.trim() : null,
        'imageFileId': uploadedImageFileId,
        'messageType': messageType,
        'senderName': currentSenderName,
      };

      final execution = await _appwriteService.callCloudFunction(
          AppwriteService.YOUR_CONSOLIDATED_FUNCTION_ID, // Use the constant
          'chat_sendMessage',
          payload);

      // Check execution status
      if (execution.status == 'failed') {
        throw Exception('Cloud function execution failed: ${execution.errors.isNotEmpty ? execution.errors : execution.responseBody}');
      }
      final responseBody = jsonDecode(execution.responseBody);

      if (responseBody['success'] == true) { // Assuming CF returns 'success'
        await loadMessagesForCurrentConversation(); // Reload messages after sending
        developer.log("Message sent successfully via CF. Doc ID might be in responseBody['data']['messageId'] or similar", name: "ChatProvider.SendMessage.Success");
        if (_authProvider.isAdmin) {
          await loadAdminConversationsSummary(refresh: true);
        }
        notifyListeners();
        return true;
      } else {
        _error = "Không thể gửi tin nhắn (CF error): ${responseBody['error'] ?? 'Lỗi không xác định'}";
        developer.log(_error!, name: "ChatProvider.SendMessage.Warning");
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = "Lỗi gửi tin nhắn: ${_getErrorMessage(e)}";
      developer.log(_error!, name: "ChatProvider.sendMessage.Catch");
      notifyListeners();
      return false;
    }
  }

  Future<void> loadAdminConversationsSummary({bool refresh = false}) async {
    if (!_authProvider.isAdmin) return;
    if (_isLoadingAdminConversations && !refresh) return;

    _isLoadingAdminConversations = true;
    if (refresh) _adminConversationsSummary = [];
    _error = null;
    notifyListeners();

    try {
      final execution = await _appwriteService.callCloudFunction(
          AppwriteService.YOUR_CONSOLIDATED_FUNCTION_ID, // Use the constant
          'chat_getAdminConversationsList',
          {} // Empty payload for this action
      );

      if (execution.status == 'failed') {
        throw Exception('Cloud function execution failed: ${execution.errors.isNotEmpty ? execution.errors : execution.responseBody}');
      }
      final responseBody = jsonDecode(execution.responseBody);

      if (responseBody['success'] == true && responseBody['data'] != null && responseBody['data']['conversations'] != null) {
        _adminConversationsSummary = List<Map<String, dynamic>>.from(responseBody['data']['conversations']);
        developer.log("Loaded ${_adminConversationsSummary.length} conversation summaries for admin via CF.", name: "ChatProvider.LoadAdminSummary");
      } else {
        throw Exception(responseBody['error'] ?? 'Failed to load admin conversations from CF (data structure error)');
      }
    } catch (e) {
      _error = "Lỗi tải danh sách hội thoại (CF): ${_getErrorMessage(e)}";
      developer.log(_error!, name: "ChatProvider.loadAdminConversations.Error");
    }
    _isLoadingAdminConversations = false;
    notifyListeners();
  }
}