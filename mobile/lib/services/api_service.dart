import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiService {
  static String? _token;

  static void setToken(String? token) {
    _token = token;
  }

  static Map<String, String> _headers({bool json = true}) {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  static Future<dynamic> get(String path) async {
    final res = await http
        .get(Uri.parse('${ApiConfig.baseUrl}$path'), headers: _headers(json: false))
        .timeout(ApiConfig.timeout);
    return _handleResponse(res);
  }

  static Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(ApiConfig.timeout);
    return _handleResponse(res);
  }

  static Future<dynamic> delete(String path) async {
    final res = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _headers(json: false),
        )
        .timeout(ApiConfig.timeout);
    return _handleResponse(res);
  }

  static Future<dynamic> postMultipart(
    String path, {
    required String fileField,
    required String filePath,
    Map<String, String> fields = const {},
  }) {
    return sendMultipart(
      'POST',
      path,
      fileField: fileField,
      filePath: filePath,
      fields: fields,
    );
  }

  static Future<dynamic> putMultipart(
    String path, {
    String? fileField,
    String? filePath,
    Map<String, String> fields = const {},
  }) {
    return sendMultipart(
      'PUT',
      path,
      fileField: fileField,
      filePath: filePath,
      fields: fields,
    );
  }

  static Future<dynamic> sendMultipart(
    String method,
    String path, {
    String? fileField,
    String? filePath,
    Map<String, String> fields = const {},
  }) async {
    final request = http.MultipartRequest(
      method,
      Uri.parse('${ApiConfig.baseUrl}$path'),
    );
    if (_token != null && _token!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.fields.addAll(fields);
    if (fileField != null && filePath != null && filePath.isNotEmpty) {
      request.files.add(await http.MultipartFile.fromPath(fileField, filePath));
    }

    final streamed = await request.send().timeout(ApiConfig.timeout);
    final res = await http.Response.fromStream(streamed);
    return _handleResponse(res);
  }

  static dynamic _handleResponse(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return null;
      return jsonDecode(res.body);
    }

    String msg = 'Lỗi kết nối (${res.statusCode})';
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['message'] != null) {
          msg = decoded['message'].toString();
        }
      } catch (_) {}
    }
    throw ApiException(res.statusCode, msg);
  }
}
