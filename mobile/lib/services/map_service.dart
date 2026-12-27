import '../models/place_model.dart';
import 'api_service.dart';

class MapService {
  Future<List<MapMarkerModel>> getMarkers({
    required double minLat,
    required double maxLat,
    required double minLng,
    required double maxLng,
    String rating = 'ALL',
  }) async {
    final data = await ApiService.get(
      '/api/map/markers?minLat=$minLat&maxLat=$maxLat&minLng=$minLng&maxLng=$maxLng&rating=$rating',
    );
    if (data is! List) return const [];
    return data
        .map((e) => MapMarkerModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PlaceTimelineModel> getPlaceTimeline(String placeId) async {
    final data = await ApiService.get('/api/places/$placeId/timeline');
    return PlaceTimelineModel.fromJson(data as Map<String, dynamic>);
  }

  Future<bool> toggleSavePlace(String placeId) async {
    final data = await ApiService.post('/api/places/$placeId/save');
    return (data as Map<String, dynamic>)['isSaved'] == true;
  }

  Future<MapSearchResponseModel> search({
    required String keyword,
    double? latitude,
    double? longitude,
  }) async {
    final encoded = Uri.encodeQueryComponent(keyword);
    var path = '/api/map/search?keyword=$encoded';
    if (latitude != null && longitude != null) {
      path += '&latitude=$latitude&longitude=$longitude';
    }
    final data = await ApiService.get(path);
    return MapSearchResponseModel.fromJson(data as Map<String, dynamic>);
  }
}
