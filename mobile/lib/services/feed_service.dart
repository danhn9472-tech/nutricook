import '../models/food_post_model.dart';
import '../models/reaction_model.dart';
import 'api_service.dart';

class FeedService {
  Future<List<FoodPostModel>> getFeed({
    int page = 1,
    int pageSize = 20,
    String? groupId,
    String? targetUserId,
  }) async {
    var path = '/api/feed?page=$page&pageSize=$pageSize';
    if (groupId != null && groupId.isNotEmpty) {
      path += '&groupId=$groupId';
    }
    if (targetUserId != null && targetUserId.isNotEmpty) {
      path += '&targetUserId=$targetUserId';
    }
    final data = await ApiService.get(path);
    if (data is! List) return const [];
    return data
        .map((e) => FoodPostModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> deletePost(String postId) async {
    await ApiService.delete('/api/posts/$postId');
  }

  Future<void> addReaction(String postId, String reactionType) async {
    await ApiService.post(
      '/api/posts/$postId/reactions',
      body: {'reactionType': reactionType},
    );
  }

  Future<List<PostReactionModel>> getReactions(String postId) async {
    final data = await ApiService.get('/api/posts/$postId/reactions');
    if (data is! List) return const [];
    return data
        .map((e) => PostReactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> sendPrivateReply(
    String postId,
    String content,
  ) async {
    final res = await ApiService.post(
      '/api/posts/$postId/private-reply',
      body: {'content': content},
    );
    return res as Map<String, dynamic>;
  }
}
