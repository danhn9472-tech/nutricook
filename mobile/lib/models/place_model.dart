class PlaceSuggestionModel {
  final String id;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final double distanceMeters;
  final int userVisitCount;
  final List<String> friendsVisited;

  const PlaceSuggestionModel({
    required this.id,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    required this.userVisitCount,
    required this.friendsVisited,
  });

  factory PlaceSuggestionModel.fromJson(Map<String, dynamic> json) {
    return PlaceSuggestionModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      address: json['address'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0,
      userVisitCount: (json['userVisitCount'] as num?)?.toInt() ?? 0,
      friendsVisited: (json['friendsVisited'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

class MapMarkerModel {
  final String placeId;
  final String name;
  final double latitude;
  final double longitude;
  final String thumbnailUrl;
  final String latestRating;
  final int myVisitCount;
  final bool isSaved;

  const MapMarkerModel({
    required this.placeId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.thumbnailUrl,
    required this.latestRating,
    required this.myVisitCount,
    this.isSaved = false,
  });

  factory MapMarkerModel.fromJson(Map<String, dynamic> json) {
    return MapMarkerModel(
      placeId: json['placeId'] as String,
      name: json['name'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
      latestRating: json['latestRating'] as String? ?? 'GOOD',
      myVisitCount: (json['myVisitCount'] as num?)?.toInt() ?? 0,
      isSaved: json['isSaved'] == true,
    );
  }
}

class MatchedTagModel {
  final String tag;
  final int matchingPlacesCount;

  const MatchedTagModel({
    required this.tag,
    required this.matchingPlacesCount,
  });

  factory MatchedTagModel.fromJson(Map<String, dynamic> json) {
    return MatchedTagModel(
      tag: json['tag'] as String? ?? '',
      matchingPlacesCount: (json['matchingPlacesCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class MatchedPlaceModel {
  final String placeId;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final double? distanceMeters;
  final String latestRating;
  final String thumbnailUrl;

  const MatchedPlaceModel({
    required this.placeId,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    this.distanceMeters,
    required this.latestRating,
    required this.thumbnailUrl,
  });

  factory MatchedPlaceModel.fromJson(Map<String, dynamic> json) {
    return MatchedPlaceModel(
      placeId: json['placeId'] as String,
      name: json['name'] as String? ?? '',
      address: json['address'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
      latestRating: json['latestRating'] as String? ?? 'GOOD',
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
    );
  }
}

class MapSearchResponseModel {
  final List<MatchedTagModel> matchedTags;
  final List<MatchedPlaceModel> matchedPlaces;

  const MapSearchResponseModel({
    this.matchedTags = const [],
    this.matchedPlaces = const [],
  });

  factory MapSearchResponseModel.fromJson(Map<String, dynamic> json) {
    return MapSearchResponseModel(
      matchedTags: (json['matchedTags'] as List<dynamic>?)
              ?.map((e) => MatchedTagModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      matchedPlaces: (json['matchedPlaces'] as List<dynamic>?)
              ?.map((e) => MatchedPlaceModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class PlaceDetailModel {
  final String id;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final bool isSavedByMe;

  const PlaceDetailModel({
    required this.id,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    this.isSavedByMe = false,
  });

  factory PlaceDetailModel.fromJson(Map<String, dynamic> json) {
    return PlaceDetailModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      address: json['address'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      isSavedByMe: json['isSavedByMe'] == true,
    );
  }
}

class MyTimelinePostModel {
  final String postId;
  final String imageUrl;
  final String rating;
  final String? caption;
  final DateTime createdAt;

  const MyTimelinePostModel({
    required this.postId,
    required this.imageUrl,
    required this.rating,
    this.caption,
    required this.createdAt,
  });

  factory MyTimelinePostModel.fromJson(Map<String, dynamic> json) {
    return MyTimelinePostModel(
      postId: json['postId'] as String,
      imageUrl: json['imageUrl'] as String? ?? '',
      rating: json['rating'] as String? ?? 'GOOD',
      caption: json['caption'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class TimelineUserModel {
  final String id;
  final String fullName;
  final String? avatarUrl;

  const TimelineUserModel({
    required this.id,
    required this.fullName,
    this.avatarUrl,
  });

  factory TimelineUserModel.fromJson(Map<String, dynamic> json) {
    return TimelineUserModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}

class FriendTimelinePostModel {
  final String postId;
  final TimelineUserModel user;
  final String imageUrl;
  final String rating;
  final String? caption;
  final DateTime createdAt;

  const FriendTimelinePostModel({
    required this.postId,
    required this.user,
    required this.imageUrl,
    required this.rating,
    this.caption,
    required this.createdAt,
  });

  factory FriendTimelinePostModel.fromJson(Map<String, dynamic> json) {
    return FriendTimelinePostModel(
      postId: json['postId'] as String,
      user: TimelineUserModel.fromJson(json['user'] as Map<String, dynamic>),
      imageUrl: json['imageUrl'] as String? ?? '',
      rating: json['rating'] as String? ?? 'GOOD',
      caption: json['caption'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class PlaceTimelineModel {
  final PlaceDetailModel place;
  final List<MyTimelinePostModel> myTimeline;
  final List<FriendTimelinePostModel> friendsPosts;

  const PlaceTimelineModel({
    required this.place,
    required this.myTimeline,
    required this.friendsPosts,
  });

  factory PlaceTimelineModel.fromJson(Map<String, dynamic> json) {
    return PlaceTimelineModel(
      place: PlaceDetailModel.fromJson(json['place'] as Map<String, dynamic>),
      myTimeline: (json['myTimeline'] as List<dynamic>?)
              ?.map((e) => MyTimelinePostModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      friendsPosts: (json['friendsPosts'] as List<dynamic>?)
              ?.map((e) => FriendTimelinePostModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}
