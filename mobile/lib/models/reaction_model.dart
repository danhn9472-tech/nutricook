class PostReactionModel {
  final String userId;
  final String fullName;
  final String? avatarUrl;
  final String reactionType;
  final DateTime createdAt;

  const PostReactionModel({
    required this.userId,
    required this.fullName,
    this.avatarUrl,
    required this.reactionType,
    required this.createdAt,
  });

  factory PostReactionModel.fromJson(Map<String, dynamic> json) {
    return PostReactionModel(
      userId: json['userId'] as String,
      fullName: json['fullName'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      reactionType: json['reactionType'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
