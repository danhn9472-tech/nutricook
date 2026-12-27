class ApiConfig {
  static const String baseUrl = 'http://10.118.202.101:5284';

  static const Duration timeout = Duration(seconds: 15);

  static String resolveMediaUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return '$baseUrl$path';
  }
}
