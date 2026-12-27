import '../models/user_model.dart';
import 'api_service.dart';

class FriendService {
  static const String qrPrefix = 'foodie://connect?code=';

  Future<List<FriendModel>> getFriends() async {
    final data = await ApiService.get('/api/friends');
    if (data is! List) return const [];
    return data
        .map((e) => FriendModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<FriendModel>> getPendingRequests() async {
    final data = await ApiService.get('/api/friends/requests');
    if (data is! List) return const [];
    return data
        .map((e) => FriendModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<FriendModel> acceptRequest(String friendId) async {
    final data = await ApiService.post('/api/friends/requests/$friendId/accept');
    return FriendModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> declineRequest(String friendId) async {
    await ApiService.post('/api/friends/requests/$friendId/decline');
  }

  Future<FriendModel> connectByCode(String rawCode) async {
    final code = extractFriendCode(rawCode) ?? rawCode.trim().toUpperCase();
    final data = await ApiService.post(
      '/api/friends/connect',
      body: {'friendCode': code},
    );
    return FriendModel.fromJson(data as Map<String, dynamic>);
  }

  /// Extracts a friend code from a `foodie://connect?code=...` URI or raw `FOOD-XXXX` string.
  static String? extractFriendCode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.toLowerCase().startsWith(qrPrefix)) {
      final code = trimmed.substring(qrPrefix.length).trim().toUpperCase();
      return code.isEmpty ? null : code;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        uri.scheme.toLowerCase() == 'foodie' &&
        uri.host.toLowerCase() == 'connect') {
      final code = uri.queryParameters['code']?.trim().toUpperCase();
      if (code != null && code.isNotEmpty) return code;
    }

    if (RegExp(r'^FOOD-[A-Z0-9]{4,10}$', caseSensitive: false).hasMatch(trimmed)) {
      return trimmed.toUpperCase();
    }

    return null;
  }
}
