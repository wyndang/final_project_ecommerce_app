// final_project/lib/providers/chat_provider.dart
import 'package:flutter/material.dart';
import 'package:final_project/services/appwrite_service.dart';
import 'package:final_project/models/appwrite_support_message.dart';
import 'package:final_project/providers/auth_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:developer' as developer;
import 'package:appwrite/appwrite.dart' as aw;

// Đảm bảo hằng số này được định nghĩa ở một nơi có thể truy cập, ví dụ AppwriteService hoặc main.dart
// const String SPECIFIC_ADMIN_USER_ID = "YOUR_ACTUAL_ADMIN_USER_ID"; // Thay bằng ID admin của bạn

class ChatProvider with ChangeNotifier {
  final AppwriteService _appwriteService;
  final AuthProvider _authProvider;

  List<AppwriteSupportMessage> _messages = [];
  bool _isLoadingMessages = false;
  String? _error;

  // ID của cuộc trò chuyện hiện tại.
  // Được tạo bằng cách ghép ID của user và admin, sắp xếp theo alphabet.
  String? _currentConversationId;

  // Khi admin xem 1 cuộc chat cụ thể với user
  String? _targetUserIdForAdminChat; // ID của user mà admin đang chat cùng
  bool _isAdminViewingSpecificUserChat = false;

  // Danh sách tóm tắt các cuộc hội thoại cho admin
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

  // Được gọi khi admin chọn một user để chat
  void setAdminViewingUserChat(String targetUserId) {
    if (!_authProvider.isAdmin || _authProvider.currentUser == null) return;

    _targetUserIdForAdminChat = targetUserId;
    _isAdminViewingSpecificUserChat = true;
    _currentConversationId = _generateConversationId(_authProvider.currentUser!.$id, targetUserId);

    _messages = []; // Xóa tin nhắn cũ
    notifyListeners();
    loadMessagesForCurrentConversation();
    developer.log("Admin is viewing chat with user: $targetUserId. Conversation ID: $_currentConversationId", name: "ChatProvider");
  }

  // Được gọi khi user thường mở chat hoặc admin quay lại danh sách chat
  void setUserChattingWithAdmin() {
    if (!_authProvider.isLoggedIn || _authProvider.currentUser == null) return;

    _targetUserIdForAdminChat = null;
    _isAdminViewingSpecificUserChat = false;
    _currentConversationId = _generateConversationId(_authProvider.currentUser!.$id, SPECIFIC_ADMIN_USER_ID);

    if (!_authProvider.isAdmin) { // Nếu là user thường, load tin nhắn ngay
      _messages = [];
      loadMessagesForCurrentConversation(); // Sẽ notify sau khi load xong
    } else { // Nếu là admin quay lại danh sách, chỉ reset, không load messages
      _messages = [];
      notifyListeners();
    }
    developer.log("User/Admin set to chat. Conversation ID: $_currentConversationId. Is Admin Viewing Specific: $_isAdminViewingSpecificUserChat", name: "ChatProvider");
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
    notifyListeners(); // Thông báo bắt đầu load

    developer.log("Loading messages for conversation: $_currentConversationId", name: "ChatProvider");

    try {
      final messageDocs = await _appwriteService.getSupportMessages(_currentConversationId!);
      _messages = messageDocs.map((doc) => AppwriteSupportMessage.fromAppwrite(doc)).toList();
      // Sắp xếp lại lần nữa để chắc chắn
      _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      developer.log("Loaded ${_messages.length} messages for conversation: $_currentConversationId", name: "ChatProvider");

      // Nếu admin đang xem chat cụ thể, đánh dấu đã đọc
      if (_authProvider.isAdmin && _isAdminViewingSpecificUserChat) {
        await _appwriteService.markConversationAsReadByAdmin(_currentConversationId!);
        // Sau khi đánh dấu đã đọc, cập nhật lại summary để icon unread biến mất
        await loadAdminConversationsSummary(refresh: true);
      }

    } catch (e) {
      _error = "Lỗi tải tin nhắn: ${_getErrorMessage(e)}";
      developer.log(_error!, name: "ChatProvider.loadMessages");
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

    // Xác định conversationId nếu chưa có (ví dụ: lần đầu gửi tin)
    if (_currentConversationId == null) {
      if (_authProvider.isAdmin && _isAdminViewingSpecificUserChat && _targetUserIdForAdminChat != null) {
        _currentConversationId = _generateConversationId(_authProvider.currentUser!.$id, _targetUserIdForAdminChat!);
      } else if (!_authProvider.isAdmin) {
        _currentConversationId = _generateConversationId(_authProvider.currentUser!.$id, SPECIFIC_ADMIN_USER_ID);
      } else {
        _error = "Không xác định được cuộc hội thoại để gửi tin nhắn.";
        notifyListeners();
        developer.log("sendMessage: Cannot determine conversation ID. Admin: ${_authProvider.isAdmin}, ViewingSpecific: $_isAdminViewingSpecificUserChat, Target: $_targetUserIdForAdminChat", name: "ChatProvider.Error");
        return false;
      }
    }

    if ((textContent == null || textContent.trim().isEmpty) && imageFile == null) {
      _error = "Nội dung tin nhắn hoặc hình ảnh không được để trống.";
      // Không notify vì có thể làm UI nhảy khi gõ nhanh
      return false;
    }

    _error = null; // Xóa lỗi cũ
    String messageType = (imageFile != null) ? 'image' : 'text';
    String? uploadedImageFileId;

    String currentSenderId = _authProvider.currentUser!.$id;
    String currentReceiverId;
    String? currentSenderName = _authProvider.currentUser!.name.isNotEmpty
        ? _authProvider.currentUser!.name
        : "User"; // Fallback name


    if (_authProvider.isAdmin && _isAdminViewingSpecificUserChat && _targetUserIdForAdminChat != null) {
      currentReceiverId = _targetUserIdForAdminChat!;
    } else if (!_authProvider.isAdmin) {
      currentReceiverId = SPECIFIC_ADMIN_USER_ID;
    } else {
      _error = "Không xác định được người nhận.";
      notifyListeners();
      developer.log("sendMessage: Cannot determine receiver. Admin: ${_authProvider.isAdmin}, ViewingSpecific: $_isAdminViewingSpecificUserChat, Target: $_targetUserIdForAdminChat", name: "ChatProvider.Error");
      return false;
    }

    // Hiển thị tin nhắn tạm thời (optimistic update) - Cân nhắc
    // AppwriteSupportMessage tempMessage = AppwriteSupportMessage(
    //   id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
    //   conversationId: _currentConversationId!,
    //   senderId: currentSenderId,
    //   receiverId: currentReceiverId,
    //   senderName: currentSenderName,
    //   isSentByAdmin: _authProvider.isAdmin,
    //   messageText: messageType == 'text' ? textContent : null,
    //   imageUrl: messageType == 'image' ? 'temp_uploading_path_or_placeholder' : null,
    //   timestamp: DateTime.now(),
    //   isReadByAdmin: false,
    //   isReadByUser: false,
    //   messageType: messageType,
    // );
    // _messages.add(tempMessage);
    // notifyListeners();

    try {
      if (imageFile != null) {
        final uploadedFile = await _appwriteService.uploadChatImage(imageFile);
        uploadedImageFileId = uploadedFile.$id;
        messageType = 'image'; // Đảm bảo type là image nếu có file
        developer.log("Image uploaded for chat: $uploadedImageFileId", name: "ChatProvider");
      }

      final newMessageDoc = await _appwriteService.createSupportMessage(
        senderId: currentSenderId,
        receiverId: currentReceiverId,
        conversationId: _currentConversationId!,
        messageContent: (messageType == 'text' && textContent != null) ? textContent.trim() : null,
        imageFileId: uploadedImageFileId, // Đây là File ID
        messageType: messageType,
        senderName: currentSenderName,
      );

      if (newMessageDoc != null) {
        // Xóa tin nhắn tạm nếu có
        // _messages.removeWhere((msg) => msg.id.startsWith('temp_'));
        // final newMessage = AppwriteSupportMessage.fromAppwrite(newMessageDoc);
        // _messages.add(newMessage);
        // _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        await loadMessagesForCurrentConversation(); // Load lại toàn bộ để đảm bảo đồng bộ và đúng thứ tự
        developer.log("Message sent successfully. Doc ID: ${newMessageDoc.$id}", name: "ChatProvider");
      } else {
        developer.log("Failed to send message, newMessageDoc is null.", name: "ChatProvider.Warning");
        // _messages.removeWhere((msg) => msg.id.startsWith('temp_')); // Xóa temp message nếu gửi thất bại
        _error = "Không thể gửi tin nhắn (server error).";
      }

      // Nếu admin gửi, cập nhật lại danh sách summary
      if(_authProvider.isAdmin){
        await loadAdminConversationsSummary(refresh: true);
      }
      notifyListeners();
      return newMessageDoc != null;

    } catch (e) {
      // _messages.removeWhere((msg) => msg.id.startsWith('temp_'));
      _error = "Lỗi gửi tin nhắn: ${_getErrorMessage(e)}";
      developer.log(_error!, name: "ChatProvider.sendMessage.Catch");
      notifyListeners();
      return false;
    }
  }

  Future<void> loadAdminConversationsSummary({bool refresh = false}) async {
    if (!_authProvider.isAdmin) return; // Chỉ admin mới gọi hàm này
    if (_isLoadingAdminConversations && !refresh) return;

    _isLoadingAdminConversations = true;
    if (refresh) _adminConversationsSummary = [];
    _error = null;
    notifyListeners();

    try {
      _adminConversationsSummary = await _appwriteService.getAdminSupportConversationsSummary();
      // Sắp xếp lại ở đây nếu cần (ví dụ theo tin nhắn cuối)
      _adminConversationsSummary.sort((a, b) {
        final tsA = DateTime.tryParse(a['lastMessageTimestamp'] ?? '');
        final tsB = DateTime.tryParse(b['lastMessageTimestamp'] ?? '');
        if (tsA == null && tsB == null) return 0;
        if (tsA == null) return 1; // nulls last
        if (tsB == null) return -1;
        return tsB.compareTo(tsA); // Mới nhất lên đầu
      });
      developer.log("Loaded ${_adminConversationsSummary.length} conversation summaries for admin.", name: "ChatProvider");
    } catch (e) {
      _error = "Lỗi tải danh sách hội thoại: ${_getErrorMessage(e)}";
      developer.log(_error!, name: "ChatProvider.loadAdminConversations");
    }
    _isLoadingAdminConversations = false;
    notifyListeners();
  }
}