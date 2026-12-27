class UserModel {
  final String id;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final String friendCode;
  final int currentStreak;

  const UserModel({
    required this.id,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    required this.friendCode,
    this.currentStreak = 0,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      username: json['username'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      friendCode: json['friendCode'] as String? ?? '',
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
    );
  }
}

class FriendModel {
  final String id;
  final String fullName;
  final String? avatarUrl;
  final String friendCode;

  const FriendModel({
    required this.id,
    required this.fullName,
    this.avatarUrl,
    required this.friendCode,
  });

  factory FriendModel.fromJson(Map<String, dynamic> json) {
    return FriendModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      friendCode: json['friendCode'] as String? ?? '',
    );
  }
}
