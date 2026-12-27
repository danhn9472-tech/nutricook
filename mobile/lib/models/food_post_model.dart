class FeedUserModel {
  final String id;
  final String fullName;
  final String? avatarUrl;

  const FeedUserModel({
    required this.id,
    required this.fullName,
    this.avatarUrl,
  });

  factory FeedUserModel.fromJson(Map<String, dynamic> json) {
    return FeedUserModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}

class FeedPlaceModel {
  final String id;
  final String name;
  final String? address;
  final double? latitude;
  final double? longitude;

  const FeedPlaceModel({
    required this.id,
    required this.name,
    this.address,
    this.latitude,
    this.longitude,
  });

  factory FeedPlaceModel.fromJson(Map<String, dynamic> json) {
    return FeedPlaceModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      address: json['address'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }
}

class FoodPostModel {
  final String id;
  final FeedUserModel user;
  final FeedPlaceModel? place;
  final bool isPrivateLocation;
  final String imageUrl;
  final String thumbnailUrl;
  final String rating;
  final String? caption;
  final List<String> tags;
  final DateTime createdAt;
  final String? myReaction;

  const FoodPostModel({
    required this.id,
    required this.user,
    this.place,
    required this.isPrivateLocation,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.rating,
    this.caption,
    this.tags = const [],
    required this.createdAt,
    this.myReaction,
  });

  factory FoodPostModel.fromJson(Map<String, dynamic> json) {
    return FoodPostModel(
      id: json['id'] as String,
      user: FeedUserModel.fromJson(json['user'] as Map<String, dynamic>),
      place: json['place'] != null
          ? FeedPlaceModel.fromJson(json['place'] as Map<String, dynamic>)
          : null,
      isPrivateLocation: json['isPrivateLocation'] as bool? ?? false,
      imageUrl: json['imageUrl'] as String? ?? '',
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
      rating: json['rating'] as String? ?? 'GOOD',
      caption: json['caption'] as String?,
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          const [],
      createdAt: DateTime.parse(json['createdAt'] as String),
      myReaction: json['myReaction'] as String?,
    );
  }
}

class CalendarDayModel {
  final String date; // yyyy-MM-dd
  final int postCount;
  final String thumbnailUrl;

  const CalendarDayModel({
    required this.date,
    required this.postCount,
    required this.thumbnailUrl,
  });

  factory CalendarDayModel.fromJson(Map<String, dynamic> json) {
    return CalendarDayModel(
      date: json['date'] as String,
      postCount: (json['postCount'] as num?)?.toInt() ?? 0,
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
    );
  }
}

class CalendarOverviewModel {
  final int currentStreak;
  final List<CalendarDayModel> days;

  const CalendarOverviewModel({
    required this.currentStreak,
    required this.days,
  });

  factory CalendarOverviewModel.fromJson(Map<String, dynamic> json) {
    return CalendarOverviewModel(
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      days: (json['days'] as List<dynamic>?)
              ?.map((e) => CalendarDayModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class CalendarDayDetailModel {
  final String id;
  final String? placeName;
  final bool isPrivateLocation;
  final String imageUrl;
  final String thumbnailUrl;
  final String rating;
  final String? caption;
  final DateTime createdAt;

  const CalendarDayDetailModel({
    required this.id,
    this.placeName,
    required this.isPrivateLocation,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.rating,
    this.caption,
    required this.createdAt,
  });

  factory CalendarDayDetailModel.fromJson(Map<String, dynamic> json) {
    return CalendarDayDetailModel(
      id: json['id'] as String,
      placeName: json['placeName'] as String?,
      isPrivateLocation: json['isPrivateLocation'] as bool? ?? false,
      imageUrl: json['imageUrl'] as String? ?? '',
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
      rating: json['rating'] as String? ?? 'GOOD',
      caption: json['caption'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
