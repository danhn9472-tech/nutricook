import 'package:flutter_dotenv/flutter_dotenv.dart';

class MapConfig {
  static String get stadiaApiKey =>
      dotenv.isInitialized ? (dotenv.env['STADIA_API_KEY'] ?? '') : '';

  static bool get hasValidKey =>
      stadiaApiKey.isNotEmpty && stadiaApiKey != 'YOUR_STADIA_API_KEY';

  static String get darkTileUrl =>
      'https://tiles.stadiamaps.com/tiles/alidade_smooth_dark/{z}/{x}/{y}.png?api_key=$stadiaApiKey';

  static String get lightTileUrl =>
      'https://tiles.stadiamaps.com/tiles/alidade_smooth/{z}/{x}/{y}.png?api_key=$stadiaApiKey';
}
