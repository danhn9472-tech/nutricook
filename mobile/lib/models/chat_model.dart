class LastMessageModel {
  final String content;
  final DateTime createdAt;

  const LastMessageModel({
    required this.content,
    required this.createdAt,
  });

  factory LastMessageModel.fromJson(Map<String, dynamic> json) {
    return LastMessageModel(
      content: json['content'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class ConversationModel {
  final String id;
  final String title;
  final String? avatarUrl;
  final bool isGroup;
  final LastMessageModel? lastMessage;

  const ConversationModel({
    required this.id,
    required this.title,
    this.avatarUrl,
    required this.isGroup,
    this.lastMessage,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      isGroup: json['isGroup'] as bool? ?? false,
      lastMessage: json['lastMessage'] != null
          ? LastMessageModel.fromJson(json['lastMessage'] as Map<String, dynamic>)
          : null,
    );
  }
}

class MessageSenderModel {
  final String id;
  final String fullName;
  final String? avatarUrl;

  const MessageSenderModel({
    required this.id,
    required this.fullName,
    this.avatarUrl,
  });

  factory MessageSenderModel.fromJson(Map<String, dynamic> json) {
    return MessageSenderModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}

class ReplyPostPreviewModel {
  final String id;
  final String thumbnailUrl;
  final String? caption;

  const ReplyPostPreviewModel({
    required this.id,
    required this.thumbnailUrl,
    this.caption,
  });

  factory ReplyPostPreviewModel.fromJson(Map<String, dynamic> json) {
    return ReplyPostPreviewModel(
      id: json['id'] as String,
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
      caption: json['caption'] as String?,
    );
  }
}

class SharedPlaceModel {
  final String id;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;

  const SharedPlaceModel({
    required this.id,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
  });

  factory SharedPlaceModel.fromJson(Map<String, dynamic> json) {
    return SharedPlaceModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      address: json['address'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }
}

class MessageModel {
  final String id;
  final MessageSenderModel sender;
  final String content;
  final ReplyPostPreviewModel? replyToPost;
  final SharedPlaceModel? sharedPlace;
  final DateTime createdAt;

  const MessageModel({
    required this.id,
    required this.sender,
    required this.content,
    this.replyToPost,
    this.sharedPlace,
    required this.createdAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] as String,
      sender: MessageSenderModel.fromJson(json['sender'] as Map<String, dynamic>),
      content: json['content'] as String? ?? '',
      replyToPost: json['replyToPost'] != null
          ? ReplyPostPreviewModel.fromJson(json['replyToPost'] as Map<String, dynamic>)
          : null,
      sharedPlace: json['sharedPlace'] != null
          ? SharedPlaceModel.fromJson(json['sharedPlace'] as Map<String, dynamic>)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
