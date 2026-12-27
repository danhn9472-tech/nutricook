import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import 'api_service.dart';

class AuthService {
  static const _tokenKey = 'auth_jwt_token';

  Future<String?> getSavedToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    ApiService.setToken(token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    ApiService.setToken(null);
  }

  Future<UserModel> login(String username, String password) async {
    final data = await ApiService.post('/api/auth/login', body: {
      'username': username,
      'password': password,
    }) as Map<String, dynamic>;

    await saveToken(data['token'] as String);
    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<UserModel> register({
    required String username,
    required String password,
    required String fullName,
  }) async {
    final data = await ApiService.post('/api/auth/register', body: {
      'username': username,
      'password': password,
      'fullName': fullName,
    }) as Map<String, dynamic>;

    await saveToken(data['token'] as String);
    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<UserModel> fetchMe() async {
    final data = await ApiService.get('/api/auth/me') as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<UserModel> updateProfile({
    String? fullName,
    String? avatarPath,
    bool removeAvatar = false,
  }) async {
    final fields = <String, String>{};
    if (fullName != null) {
      fields['FullName'] = fullName.trim();
    }
    if (removeAvatar) {
      fields['RemoveAvatar'] = 'true';
    }

    final data = await ApiService.putMultipart(
      '/api/auth/me',
      fileField: avatarPath != null ? 'Avatar' : null,
      filePath: avatarPath,
      fields: fields,
    ) as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }
}
