import '../models/chat_model.dart';
import '../models/user_model.dart';
import 'api_service.dart';

class ChatService {
  Future<List<ConversationModel>> getConversations() async {
    final data = await ApiService.get('/api/conversations');
    if (data is! List) return const [];
    return data
        .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> getOrCreateDirectConversation(
    String friendId,
  ) async {
    final data = await ApiService.post('/api/conversations/direct/$friendId');
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createGroup({
    required String title,
    required List<String> memberIds,
  }) async {
    final data = await ApiService.post(
      '/api/conversations',
      body: {'title': title, 'memberIds': memberIds},
    );
    return data as Map<String, dynamic>;
  }

  Future<List<MessageModel>> getMessages(
    String conversationId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await ApiService.get(
      '/api/conversations/$conversationId/messages?page=$page&pageSize=$pageSize',
    );
    if (data is! List) return const [];
    return data
        .map((e) => MessageModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MessageModel> sendMessage(
    String conversationId,
    String content, {
    String? replyToPostId,
    String? sharedPlaceId,
  }) async {
    final body = <String, dynamic>{'content': content};
    if (replyToPostId != null) {
      body['replyToPostId'] = replyToPostId;
    }
    if (sharedPlaceId != null) {
      body['sharedPlaceId'] = sharedPlaceId;
    }
    final data = await ApiService.post(
      '/api/conversations/$conversationId/messages',
      body: body,
    );
    return MessageModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<FriendModel>> getFriends() async {
    final data = await ApiService.get('/api/friends');
    if (data is! List) return const [];
    return data
        .map((e) => FriendModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
