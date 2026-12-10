import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum LoginResult { success, incorrectCredentials, unverifiedEmail, error }

class ApiService {
  static void Function()? onUnauthorized;

  static void _checkResponse(http.BaseResponse response) {
    if (response.statusCode == 401) {
      onUnauthorized?.call();
    }
  }

  static String get baseUrl {
    // Por defecto conecta al servidor VPS de producción (200.13.4.213/api/movil).
    // Para pruebas locales, puedes usar '--dart-define=API_URL=http://localhost:8000' o cambiar el default.
    const url = String.fromEnvironment('API_URL', defaultValue: 'http://35.175.49.79/api/movil');
    return url;
  }

  static String normalizeImageUrl(String url) {
    if (url.isEmpty) return url;
    if (url.startsWith('http://') || url.startsWith('https://') || url.startsWith('assets/')) {
      return url;
    }
    final base = baseUrl;
    final cleanUrl = url.startsWith('/') ? url : '/$url';
    return '$base$cleanUrl';
  }

  static List<String> normalizeImageUrls(List<dynamic>? urls) {
    if (urls == null) return [];
    return urls.map((u) => normalizeImageUrl(u.toString())).toList();
  }

  static const String _tokenKey = 'auth_token';

  // Cache maps for user profiles and reports
  static final Map<int, _CacheEntry<Map<String, dynamic>>> _userProfileCache = {};
  static final Map<int, _CacheEntry<List<dynamic>>> _userReportsCache = {};

  static void clearCache() {
    _userProfileCache.clear();
    _userReportsCache.clear();
  }

  // Helper to get saved token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Helper to save token
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  // Helper to clear token
  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  // Helper for authorized headers
  static Future<Map<String, String>> _headers({bool json = true}) async {
    final headers = <String, String>{};
    if (json) {
      headers['Content-Type'] = 'application/json';
    }
    final token = await getToken();
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // ---------------- AUTH API ----------------

  static Future<LoginResult> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'username': email,
          'password': password,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['access_token'];
        if (token != null) {
          await saveToken(token);
          return LoginResult.success;
        }
      } else if (response.statusCode == 403) {
        return LoginResult.unverifiedEmail;
      } else if (response.statusCode == 401) {
        return LoginResult.incorrectCredentials;
      }
      return LoginResult.error;
    } catch (e) {
      debugPrint('Error en login: $e');
      return LoginResult.error;
    }
  }

  static Future<bool> register(String fullName, String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
          'full_name': fullName,
        }),
      );

      if (response.statusCode == 201) {
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error en registro: $e');
      return false;
    }
  }

  // ---------------- AUTH VERIFICATION & RECOVERY API ----------------

  static Future<bool> verifyEmail(String email, String code) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/verify-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'code': code,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error en verifyEmail: $e');
      return false;
    }
  }

  static Future<bool> forgotPassword(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error en forgotPassword: $e');
      return false;
    }
  }

  static Future<bool> resetPassword(String email, String code, String newPassword) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'code': code,
          'new_password': newPassword,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error en resetPassword: $e');
      return false;
    }
  }

  // ---------------- USER API ----------------

  static Future<Map<String, dynamic>?> getProfile() async {
    try {
      final headers = await _headers();
      final response = await http.get(
        Uri.parse('$baseUrl/api/users/profile'),
        headers: headers,
      );
      _checkResponse(response);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('Error obteniendo perfil: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> updateProfile({
    String? fullName,
    String? email,
    String? bio,
    String? location,
    bool? notificationsEnabled,
    double? notificationRadiusKm,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final headers = await _headers();
      final body = <String, dynamic>{};
      if (fullName != null) body['full_name'] = fullName;
      if (email != null) body['email'] = email;
      if (bio != null) body['bio'] = bio;
      if (location != null) body['location'] = location;
      if (notificationsEnabled != null) {
        body['notifications_enabled'] = notificationsEnabled;
      }
      if (notificationRadiusKm != null) {
        body['notification_radius_km'] = notificationRadiusKm;
      }
      if (latitude != null) body['latitude'] = latitude;
      if (longitude != null) body['longitude'] = longitude;

      final response = await http.put(
        Uri.parse('$baseUrl/api/users/profile'),
        headers: headers,
        body: jsonEncode(body),
      );
      _checkResponse(response);

      if (response.statusCode == 200) {
        clearCache();
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('Error actualizando perfil: $e');
      return null;
    }
  }

  // ---------------- REPORTS API ----------------

  static Future<List<dynamic>> getReports({
    int skip = 0,
    int limit = 10,
    String? category,
    String? severity,
    String? search,
  }) async {
    try {
      final headers = await _headers();
      String url = '$baseUrl/api/reports?skip=$skip&limit=$limit';
      if (category != null && category.isNotEmpty) {
        url += '&category=${Uri.encodeComponent(category)}';
      }
      if (severity != null && severity.isNotEmpty) {
        url += '&severity=${Uri.encodeComponent(severity)}';
      }
      if (search != null && search.isNotEmpty) {
        url += '&search=${Uri.encodeComponent(search)}';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );
      _checkResponse(response);

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      }
      return [];
    } catch (e) {
      debugPrint('Error obteniendo reportes: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> createReport({
    required String title,
    required String description,
    required double latitude,
    required double longitude,
    required String address,
    required String category,
    required String severity,
    required List<String> imageUrls,
  }) async {
    try {
      final headers = await _headers();
      final response = await http.post(
        Uri.parse('$baseUrl/api/reports'),
        headers: headers,
        body: jsonEncode({
          'title': title,
          'description': description,
          'latitude': latitude,
          'longitude': longitude,
          'address': address,
          'category': category,
          'severity': severity,
          'image_urls': imageUrls,
        }),
      );
      _checkResponse(response);

      if (response.statusCode == 201) {
        clearCache();
        return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('Error creando reporte: $e');
      return null;
    }
  }

  static Future<String?> uploadImage(String filePath) async {
    try {
      final token = await getToken();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/reports/upload-image'),
      );
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      _checkResponse(response);

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['url'] as String;
      }
      return null;
    } catch (e) {
      debugPrint('Error subiendo imagen: $e');
      return null;
    }
  }

  static Future<bool> toggleLike(int reportId) async {
    try {
      final headers = await _headers();
      final response = await http.post(
        Uri.parse('$baseUrl/api/reports/$reportId/like'),
        headers: headers,
      );
      _checkResponse(response);

      if (response.statusCode == 200) {
        clearCache();
        final data = jsonDecode(response.body);
        return data['liked'] as bool;
      }
      return false;
    } catch (e) {
      debugPrint('Error en toggleLike: $e');
      return false;
    }
  }

  // ---------------- COMMENTS API ----------------

  static Future<List<dynamic>> getComments(int reportId) async {
    try {
      final headers = await _headers();
      final response = await http.get(
        Uri.parse('$baseUrl/api/reports/$reportId/comments'),
        headers: headers,
      );
      _checkResponse(response);

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      }
      return [];
    } catch (e) {
      debugPrint('Error obteniendo comentarios: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> addComment(int reportId, String content) async {
    try {
      final headers = await _headers();
      final response = await http.post(
        Uri.parse('$baseUrl/api/reports/$reportId/comments'),
        headers: headers,
        body: jsonEncode({'content': content}),
      );
      _checkResponse(response);

      if (response.statusCode == 201) {
        clearCache();
        return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('Error agregando comentario: $e');
      return null;
    }
  }

  // ---------------- NOTIFICATIONS API ----------------

  static Future<List<dynamic>> getNotifications() async {
    try {
      final headers = await _headers();
      final response = await http.get(
        Uri.parse('$baseUrl/api/notifications'),
        headers: headers,
      );
      _checkResponse(response);

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      }
      return [];
    } catch (e) {
      debugPrint('Error obteniendo notificaciones: $e');
      return [];
    }
  }

  static Future<bool> markNotificationAsRead(int id) async {
    try {
      final headers = await _headers();
      final response = await http.put(
        Uri.parse('$baseUrl/api/notifications/$id/read'),
        headers: headers,
      );
      _checkResponse(response);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error marcando notificación como leída: $e');
      return false;
    }
  }

  static Future<bool> markAllNotificationsAsRead() async {
    try {
      final headers = await _headers();
      final response = await http.put(
        Uri.parse('$baseUrl/api/notifications/read-all'),
        headers: headers,
      );
      _checkResponse(response);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error marcando todas las notificaciones: $e');
      return false;
    }
  }

  static Future<bool> deleteNotification(int id) async {
    try {
      final headers = await _headers();
      final response = await http.delete(
        Uri.parse('$baseUrl/api/notifications/$id'),
        headers: headers,
      );
      _checkResponse(response);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error deleting notification: $e');
      return false;
    }
  }

  static Future<bool> deleteReport(int reportId) async {
    try {
      final headers = await _headers();
      final response = await http.delete(
        Uri.parse('$baseUrl/api/reports/$reportId'),
        headers: headers,
      );
      _checkResponse(response);
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error deleting report: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getUserProfile(int userId) async {
    if (_userProfileCache.containsKey(userId)) {
      final entry = _userProfileCache[userId]!;
      if (!entry.isExpired(const Duration(seconds: 60))) {
        return entry.data;
      } else {
        _userProfileCache.remove(userId);
      }
    }
    try {
      final headers = await _headers();
      final response = await http.get(
        Uri.parse('$baseUrl/api/users/$userId'),
        headers: headers,
      );
      _checkResponse(response);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        _userProfileCache[userId] = _CacheEntry(data);
        return data;
      }
      return null;
    } catch (e) {
      debugPrint('Error obtaining public user profile: $e');
      return null;
    }
  }

  static Future<List<dynamic>> getUserReports(int userId) async {
    if (_userReportsCache.containsKey(userId)) {
      final entry = _userReportsCache[userId]!;
      if (!entry.isExpired(const Duration(seconds: 60))) {
        return entry.data;
      } else {
        _userReportsCache.remove(userId);
      }
    }
    try {
      final headers = await _headers();
      final response = await http.get(
        Uri.parse('$baseUrl/api/users/$userId/reports'),
        headers: headers,
      );
      _checkResponse(response);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
        _userReportsCache[userId] = _CacheEntry(data);
        return data;
      }
      return [];
    } catch (e) {
      debugPrint('Error obtaining public user reports: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> updateReportStatus(int reportId, String status) async {
    try {
      final headers = await _headers();
      headers['Content-Type'] = 'application/json';
      final response = await http.put(
        Uri.parse('$baseUrl/api/reports/$reportId/status'),
        headers: headers,
        body: jsonEncode({'status': status}),
      );
      _checkResponse(response);
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('Error actualizando estado del reporte: $e');
      return null;
    }
  }
}

class _CacheEntry<T> {
  final T data;
  final DateTime timestamp;

  _CacheEntry(this.data) : timestamp = DateTime.now();

  bool isExpired(Duration duration) {
    return DateTime.now().difference(timestamp) > duration;
  }
}
