import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import 'api_service.dart';
import 'auth_service.dart';

class AppState extends ChangeNotifier {
  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal();

  final AuthService _authService = AuthService();

  UserModel? currentUser;
  bool isInitialized = false;

  bool get isAuthenticated => currentUser != null;

  Future<void> init() async {
    if (isInitialized) return;
    final token = await _authService.getSavedToken();
    if (token != null && token.isNotEmpty) {
      ApiService.setToken(token);
      try {
        currentUser = await _authService.fetchMe();
      } catch (_) {
        await _authService.clearToken();
        currentUser = null;
      }
    }
    isInitialized = true;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    currentUser = await _authService.login(username, password);
    notifyListeners();
  }

  Future<void> register({
    required String username,
    required String password,
    required String fullName,
  }) async {
    currentUser = await _authService.register(
      username: username,
      password: password,
      fullName: fullName,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await _authService.clearToken();
    currentUser = null;
    notifyListeners();
  }

  Future<void> updateProfile({
    String? fullName,
    String? avatarPath,
    bool removeAvatar = false,
  }) async {
    currentUser = await _authService.updateProfile(
      fullName: fullName,
      avatarPath: avatarPath,
      removeAvatar: removeAvatar,
    );
    notifyListeners();
  }

  void updateStreak(int newStreak) {
    final user = currentUser;
    if (user == null) return;
    currentUser = UserModel(
      id: user.id,
      username: user.username,
      fullName: user.fullName,
      avatarUrl: user.avatarUrl,
      friendCode: user.friendCode,
      currentStreak: newStreak,
    );
    notifyListeners();
  }
}
