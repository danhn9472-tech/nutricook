import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/place_model.dart';
import 'api_service.dart';

class PlaceAutocompleteItem {
  final String? id;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final double? distanceMeters;
  final bool isFromDb;

  const PlaceAutocompleteItem({
    this.id,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    this.distanceMeters,
    required this.isFromDb,
  });
}

class PredictFoodTagsResult {
  final bool isFood;
  final String? label;
  final double confidence;
  final List<String> tags;

  const PredictFoodTagsResult({
    required this.isFood,
    this.label,
    required this.confidence,
    required this.tags,
  });

  factory PredictFoodTagsResult.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'] as List<dynamic>? ?? const [];
    return PredictFoodTagsResult(
      isFood: json['isFood'] == true,
      label: json['label'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      tags: rawTags.map((e) => e.toString()).toList(),
    );
  }
}

class PostService {
  Future<List<PlaceSuggestionModel>> getNearbySuggestions({
    required double latitude,
    required double longitude,
    double radiusMeters = 100,
  }) async {
    final data = await ApiService.get(
      '/api/places/nearby-suggestions?latitude=$latitude&longitude=$longitude&radiusMeters=$radiusMeters',
    );
    if (data is! List) return const [];
    return data
        .map((e) => PlaceSuggestionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PlaceAutocompleteItem>> searchPlacesAutocomplete({
    required String query,
    required double latitude,
    required double longitude,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    final results = await Future.wait([
      _searchDbPlaces(trimmed, latitude, longitude),
      _searchPhotonPlaces(trimmed, latitude, longitude),
    ]);

    final dbItems = results[0];
    final photonItems = results[1];

    final seenKeys = dbItems
        .map((e) => '${e.name.toLowerCase()}|${e.address?.toLowerCase() ?? ''}')
        .toSet();
    final merged = <PlaceAutocompleteItem>[...dbItems];
    for (final item in photonItems) {
      final key = '${item.name.toLowerCase()}|${item.address?.toLowerCase() ?? ''}';
      if (!seenKeys.contains(key)) {
        merged.add(item);
        seenKeys.add(key);
      }
    }
    return merged;
  }

  Future<List<PlaceAutocompleteItem>> _searchDbPlaces(
    String query,
    double latitude,
    double longitude,
  ) async {
    try {
      final encoded = Uri.encodeQueryComponent(query);
      final data = await ApiService.get(
        '/api/places/autocomplete?query=$encoded&latitude=$latitude&longitude=$longitude&limit=5',
      );
      if (data is! List) return const [];
      return data.map((e) {
        final m = e as Map<String, dynamic>;
        return PlaceAutocompleteItem(
          id: m['id'] as String?,
          name: m['name'] as String? ?? '',
          address: m['address'] as String?,
          latitude: (m['latitude'] as num?)?.toDouble() ?? latitude,
          longitude: (m['longitude'] as num?)?.toDouble() ?? longitude,
          distanceMeters: (m['distanceMeters'] as num?)?.toDouble(),
          isFromDb: true,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<PlaceAutocompleteItem>> _searchPhotonPlaces(
    String query,
    double latitude,
    double longitude,
  ) async {
    try {
      final uri = Uri.https('photon.komoot.io', '/api/', {
        'q': query,
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'zoom': '15',
        'limit': '6',
      });
      final res = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return const [];

      final decoded = jsonDecode(res.body);
      if (decoded is! Map<String, dynamic>) return const [];
      final features = decoded['features'] as List<dynamic>? ?? const [];

      const distanceCalc = Distance();
      final origin = LatLng(latitude, longitude);
      final items = <PlaceAutocompleteItem>[];
      for (final f in features) {
        final feature = f as Map<String, dynamic>;
        final props = feature['properties'] as Map<String, dynamic>? ?? const {};
        final geom = feature['geometry'] as Map<String, dynamic>? ?? const {};
        final coords = geom['coordinates'] as List<dynamic>?;
        final name = (props['name'] as String?)?.trim() ?? '';
        if (name.isEmpty || coords == null || coords.length < 2) continue;

        final lng = (coords[0] as num).toDouble();
        final lat = (coords[1] as num).toDouble();
        final meters = distanceCalc.as(
          LengthUnit.Meter,
          origin,
          LatLng(lat, lng),
        );

        final parts = <String>[
          if ((props['housenumber'] as String?)?.isNotEmpty ?? false)
            props['housenumber'] as String,
          if ((props['street'] as String?)?.isNotEmpty ?? false)
            props['street'] as String,
          if ((props['district'] as String?)?.isNotEmpty ?? false)
            props['district'] as String,
          if ((props['city'] as String?)?.isNotEmpty ?? false)
            props['city'] as String,
        ];

        items.add(
          PlaceAutocompleteItem(
            name: name,
            address: parts.isEmpty ? null : parts.join(', '),
            latitude: lat,
            longitude: lng,
            distanceMeters: meters.roundToDouble(),
            isFromDb: false,
          ),
        );
      }
      items.sort(
        (a, b) => (a.distanceMeters ?? 0).compareTo(b.distanceMeters ?? 0),
      );
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<String?> reverseGeocode(double latitude, double longitude) async {
    try {
      final uri = Uri.https('photon.komoot.io', '/reverse', {
        'lat': latitude.toString(),
        'lon': longitude.toString(),
      });
      final res = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;

      final decoded = jsonDecode(res.body);
      if (decoded is! Map<String, dynamic>) return null;
      final features = decoded['features'] as List<dynamic>? ?? const [];
      if (features.isEmpty) return null;

      final props =
          (features.first as Map<String, dynamic>)['properties']
              as Map<String, dynamic>? ??
          const {};
      final parts = <String>[
        if ((props['name'] as String?)?.isNotEmpty ?? false)
          props['name'] as String,
        if ((props['housenumber'] as String?)?.isNotEmpty ?? false)
          props['housenumber'] as String,
        if ((props['street'] as String?)?.isNotEmpty ?? false)
          props['street'] as String,
        if ((props['district'] as String?)?.isNotEmpty ?? false)
          props['district'] as String,
        if ((props['city'] as String?)?.isNotEmpty ?? false)
          props['city'] as String,
      ];
      if (parts.isEmpty) return null;
      return parts.toSet().join(', ');
    } catch (_) {
      return null;
    }
  }

  Future<PredictFoodTagsResult> predictFoodTags(String imagePath) async {
    final res = await ApiService.postMultipart(
      '/api/posts/predict-tags',
      fileField: 'image',
      filePath: imagePath,
    );
    return PredictFoodTagsResult.fromJson(res as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> createPost({
    required String imagePath,
    required String rating,
    String? caption,
    required bool isPrivateLocation,
    String? placeId,
    String? newPlaceName,
    String? newPlaceAddress,
    double? latitude,
    double? longitude,
    List<String> tags = const [],
    String visibility = 'FRIENDS',
  }) async {
    final fields = <String, String>{
      'Rating': rating,
      'IsPrivateLocation': isPrivateLocation.toString(),
      'Visibility': visibility,
    };

    if (caption != null && caption.trim().isNotEmpty) {
      fields['Caption'] = caption.trim();
    }
    if (!isPrivateLocation) {
      if (placeId != null && placeId.isNotEmpty) {
        fields['PlaceId'] = placeId;
      } else if (newPlaceName != null && newPlaceName.trim().isNotEmpty) {
        fields['NewPlaceName'] = newPlaceName.trim();
        if (newPlaceAddress != null && newPlaceAddress.trim().isNotEmpty) {
          fields['NewPlaceAddress'] = newPlaceAddress.trim();
        }
        if (latitude != null) fields['Latitude'] = latitude.toString();
        if (longitude != null) fields['Longitude'] = longitude.toString();
      }
    }
    if (tags.isNotEmpty) {
      fields['Tags'] = jsonEncode(tags);
    }

    final res = await ApiService.postMultipart(
      '/api/posts',
      fileField: 'Image',
      filePath: imagePath,
      fields: fields,
    );
    return res as Map<String, dynamic>;
  }
}
