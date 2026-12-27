import 'package:geolocator/geolocator.dart';

class LocationService {
  static const double defaultLat = 10.8019;
  static const double defaultLng = 106.7145;

  static String formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)}km';
    }
    return '${meters.round()}m';
  }

  static Future<({double latitude, double longitude, bool isRealGps})>
      getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return (latitude: defaultLat, longitude: defaultLng, isRealGps: false);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return (latitude: defaultLat, longitude: defaultLng, isRealGps: false);
      }

      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
        return (
          latitude: pos.latitude,
          longitude: pos.longitude,
          isRealGps: true,
        );
      } catch (_) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          return (
            latitude: last.latitude,
            longitude: last.longitude,
            isRealGps: true,
          );
        }
        return (latitude: defaultLat, longitude: defaultLng, isRealGps: false);
      }
    } catch (_) {
      return (latitude: defaultLat, longitude: defaultLng, isRealGps: false);
    }
  }
}
