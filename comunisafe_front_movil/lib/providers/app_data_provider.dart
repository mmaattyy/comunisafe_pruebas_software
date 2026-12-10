import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/report.dart';
import '../models/comment.dart';
import '../models/user_profile.dart';
import '../models/notification.dart';
import '../models/mock_data.dart';
import '../config/map_config.dart';
import '../services/api_service.dart';
import '../utils/image_utils.dart';

class AppDataProvider extends ChangeNotifier {
  bool _isAuthenticated = false;
  bool _isSessionActive = false;
  late UserProfile _profile;
  late List<Report> _reports;
  late Map<String, List<Comment>> _commentsByReport;
  late List<ActivityNotification> _activity;
  bool _isLoading = false;
  List<String> _dismissedEmergencyIds = [];
  List<String> _readEmergencyIds = [];
  bool _isLoadingMore = false;
  bool _hasMoreReports = true;
  bool _isInitComplete = false;

  bool get isAuthenticated => _isAuthenticated;
  bool get isInitComplete => _isInitComplete;
  UserProfile get profile => _profile;
  List<Report> get reports => _reports;
  Map<String, List<Comment>> get commentsByReport => _commentsByReport;
  List<ActivityNotification> get activity => _activity;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreReports => _hasMoreReports;
  List<String> get dismissedEmergencyIds => _dismissedEmergencyIds;
  List<String> get readEmergencyIds => _readEmergencyIds;

  AppDataProvider() {
    _profile = defaultProfile;
    _reports = [];
    _commentsByReport = {};
    _activity = [];
    
    ApiService.onUnauthorized = () {
      logout();
    };

    _checkSession();
  }

  Future<void> _checkSession() async {
    _isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    _dismissedEmergencyIds = prefs.getStringList('dismissed_emergencies') ?? [];
    _readEmergencyIds = prefs.getStringList('read_emergencies') ?? [];

    final token = await ApiService.getToken();
    if (token != null) {
      final prefs = await SharedPreferences.getInstance();
      final rememberMe = prefs.getBool('remember_me') ?? false;
      final loginTimeMs = prefs.getInt('login_time') ?? 0;
      final lastActivityMs = prefs.getInt('last_activity') ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      bool sessionIsValid = true;
      if (rememberMe) {
        // Expire after 30 days
        final thirtyDaysMs = 30 * 24 * 60 * 60 * 1000;
        if (nowMs - loginTimeMs > thirtyDaysMs) {
          sessionIsValid = false;
        }
      } else {
        // If not rememberMe:
        // 1. If this is a fresh app launch, expire it (lasts until app closes)
        if (!_isSessionActive) {
          sessionIsValid = false;
        } else {
          // 2. Check 30 minutes inactivity
          final thirtyMinsMs = 30 * 60 * 1000;
          if (nowMs - lastActivityMs > thirtyMinsMs) {
            sessionIsValid = false;
          }
        }
      }

      if (sessionIsValid) {
        final success = await _loadAllData();
        if (success) {
          _isAuthenticated = true;
          _isSessionActive = true;
          await prefs.setInt('last_activity', nowMs);
          if (_profile.notificationsEnabled) {
            requestNotificationPermission();
          }
        } else {
          await ApiService.clearToken();
          _isAuthenticated = false;
          _isSessionActive = false;
        }
      } else {
        await ApiService.clearToken();
        _isAuthenticated = false;
        _isSessionActive = false;
      }
    }

    _isLoading = false;
    _isInitComplete = true;
    notifyListeners();
  }

  Report _mapJsonToReport(dynamic r) {
    final double lat = r['latitude']?.toDouble() ?? 0.0;
    final double lng = r['longitude']?.toDouble() ?? 0.0;
    final List<dynamic>? imgs = r['image_urls'];
    final List<String> imagesList = ApiService.normalizeImageUrls(imgs);
    final String mainImg = imagesList.isNotEmpty 
        ? imagesList.first 
        : 'https://images.unsplash.com/photo-1539034629914-0e70a1243587?auto=format&fit=crop&w=1080&q=80';
    
    return Report(
      id: r['id'].toString(),
      title: r['title'],
      description: r['description'],
      category: r['category'],
      severity: r['severity'],
      location: r['address'] ?? '',
      image: mainImg,
      images: imagesList.isNotEmpty ? imagesList : [mainImg],
      likes: r['likes_count'] ?? 0,
      comments: r['comments_count'] ?? 0,
      views: 0,
      authorId: r['author']['id'].toString(),
      authorName: r['author']['full_name'],
      createdAt: r['created_at'] != null 
          ? r['created_at'].toString().split('.')[0].replaceAll('T', ' ')
          : 'Reciente',
      coordinates: Coordinates(lat: lat, lng: lng),
      isLiked: r['user_liked'] ?? false,
      status: r['status'] ?? 'abierto',
      municipalityTicket: r['municipality_ticket'],
    );
  }

  Future<bool> _loadAllData() async {
    try {
      // 1. Load profile
      final profileData = await ApiService.getProfile();
      if (profileData == null) return false;

      _profile = UserProfile(
        id: profileData['id'].toString(),
        name: profileData['full_name'],
        email: profileData['email'],
        bio: profileData['bio'] ?? '',
        location: profileData['location'] ?? '',
        latitude: (profileData['latitude'] ?? -38.737).toDouble(),
        longitude: (profileData['longitude'] ?? -72.591).toDouble(),
        since: profileData['created_at'] != null 
            ? profileData['created_at'].toString().split('T')[0]
            : 'Hoy',
        notificationsEnabled: profileData['notifications_enabled'] ?? true,
        notificationRadiusKm: (profileData['notification_radius_km'] ?? 5.0).toDouble(),
        role: profileData['role'] ?? 'citizen',
      );

      // Async background update of current GPS coordinates to the server if permission is already granted
      _updateCurrentLocationOnServer();

      // 2. Load reports
      final reportsData = await ApiService.getReports(skip: 0, limit: 10);
      _reports = reportsData.map((r) => _mapJsonToReport(r)).toList();
      _hasMoreReports = reportsData.length == 10;
      _isLoadingMore = false;

      // 3. Initialize empty comments map (comments will load on demand)
      _commentsByReport = {};

      // 4. Load notifications
      final notificationsData = await ApiService.getNotifications();
      _activity = notificationsData.map((n) {
        return ActivityNotification(
          id: n['id'].toString(),
          type: n['type'],
          title: n['title'],
          description: n['body'],
          createdAt: n['created_at'] != null 
              ? n['created_at'].toString().split('T')[0]
              : 'Reciente',
          read: n['is_read'] ?? false,
          group: 'hoy',
        );
      }).toList();

      return true;
    } catch (e) {
      debugPrint('Error cargando datos: $e');
      return false;
    }
  }

  Future<bool> checkSessionValidity() async {
    if (!_isAuthenticated) return false;
    final token = await ApiService.getToken();
    if (token == null) {
      await logout();
      return false;
    }
    
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('remember_me') ?? false;
    final loginTimeMs = prefs.getInt('login_time') ?? 0;
    final lastActivityMs = prefs.getInt('last_activity') ?? 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    bool sessionIsValid = true;
    if (rememberMe) {
      final thirtyDaysMs = 30 * 24 * 60 * 60 * 1000;
      if (nowMs - loginTimeMs > thirtyDaysMs) {
        sessionIsValid = false;
      }
    } else {
      final thirtyMinsMs = 30 * 60 * 1000;
      if (nowMs - lastActivityMs > thirtyMinsMs) {
        sessionIsValid = false;
      }
    }

    if (!sessionIsValid) {
      await logout();
      return false;
    }

    await prefs.setInt('last_activity', nowMs);
    return true;
  }

  Future<LoginResult> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    _isLoading = true;
    notifyListeners();

    final result = await ApiService.login(email, password);
    if (result == LoginResult.success) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('remember_me', rememberMe);
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt('login_time', nowMs);
      await prefs.setInt('last_activity', nowMs);

      final loaded = await _loadAllData();
      if (loaded) {
        _isAuthenticated = true;
        _isSessionActive = true;
        if (_profile.notificationsEnabled) {
          requestNotificationPermission();
        }
      } else {
        await ApiService.clearToken();
        _isAuthenticated = false;
        _isSessionActive = false;
      }
    }

    _isLoading = false;
    notifyListeners();
    return result;
  }

  Future<bool> requestNotificationPermission() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    final success = await ApiService.register(fullName, email, password);
    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await ApiService.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('dismissed_emergencies');
    await prefs.remove('read_emergencies');
    _dismissedEmergencyIds = [];
    _readEmergencyIds = [];

    _isAuthenticated = false;
    _reports = [];
    _commentsByReport = {};
    _activity = [];

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshReports({
    String? category,
    String? severity,
    String? search,
  }) async {
    _isLoading = true;
    _hasMoreReports = true;
    _reports = [];
    notifyListeners();

    ApiService.clearCache();
    try {
      final reportsData = await ApiService.getReports(
        skip: 0,
        limit: 10,
        category: category,
        severity: severity,
        search: search,
      );

      _reports = reportsData.map((r) => _mapJsonToReport(r)).toList();
      if (reportsData.length < 10) {
        _hasMoreReports = false;
      }
    } catch (e) {
      debugPrint('Error al refrescar reportes: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreReports({
    String? category,
    String? severity,
    String? search,
  }) async {
    if (_isLoadingMore || !_hasMoreReports) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final reportsData = await ApiService.getReports(
        skip: _reports.length,
        limit: 10,
        category: category,
        severity: severity,
        search: search,
      );

      if (reportsData.isEmpty) {
        _hasMoreReports = false;
      } else {
        final newReports = reportsData.map((r) => _mapJsonToReport(r)).toList();
        for (final report in newReports) {
          if (!_reports.any((r) => r.id == report.id)) {
            _reports.add(report);
          }
        }
        if (reportsData.length < 10) {
          _hasMoreReports = false;
        }
      }
    } catch (e) {
      debugPrint('Error cargando más reportes: $e');
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<bool> verifyEmail(String email, String code) async {
    _isLoading = true;
    notifyListeners();
    final success = await ApiService.verifyEmail(email, code);
    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<bool> sendForgotPasswordCode(String email) async {
    _isLoading = true;
    notifyListeners();
    final success = await ApiService.forgotPassword(email);
    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<bool> resetPassword(String email, String code, String newPassword) async {
    _isLoading = true;
    notifyListeners();
    final success = await ApiService.resetPassword(email, code, newPassword);
    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<void> loadCommentsForReport(String reportId) async {
    try {
      final int repId = int.parse(reportId);
      final commentsData = await ApiService.getComments(repId);
      _commentsByReport[reportId] = commentsData.map((c) {
        return Comment(
          id: c['id'].toString(),
          authorId: c['author']['id'].toString(),
          authorName: c['author']['full_name'],
          text: c['content'],
          createdAt: c['created_at'] != null 
              ? c['created_at'].toString().split('.')[0].replaceAll('T', ' ')
              : 'Reciente',
        );
      }).toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Error cargando comentarios para el reporte $reportId: $e');
    }
  }

  Future<void> toggleLike(String reportId) async {
    if (!await checkSessionValidity()) return;
    final int repId = int.parse(reportId);
    final isNowLiked = await ApiService.toggleLike(repId);
    
    _reports = _reports.map((report) {
      if (report.id != reportId) return report;
      return report.copyWith(
        isLiked: isNowLiked,
        likes: isNowLiked ? report.likes + 1 : max(0, report.likes - 1),
      );
    }).toList();
    notifyListeners();
  }

  Future<bool> updateReportStatus(String reportId, String status) async {
    if (!await checkSessionValidity()) return false;
    final int repId = int.parse(reportId);
    final updatedData = await ApiService.updateReportStatus(repId, status);
    if (updatedData != null) {
      _reports = _reports.map((report) {
        if (report.id != reportId) return report;
        return report.copyWith(
          status: updatedData['status'],
          municipalityTicket: updatedData['municipality_ticket'],
        );
      }).toList();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> deleteReport(String reportId) async {
    if (!await checkSessionValidity()) return false;
    _isLoading = true;
    notifyListeners();

    try {
      final int repId = int.parse(reportId);
      final success = await ApiService.deleteReport(repId);
      if (success) {
        _reports.removeWhere((r) => r.id == reportId);
        _commentsByReport.remove(reportId);
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Error deleting report in Provider: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> addComment(String reportId, String text) async {
    if (!await checkSessionValidity()) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final int repId = int.parse(reportId);
    final commentData = await ApiService.addComment(repId, trimmed);
    if (commentData != null) {
      final newComment = Comment(
        id: commentData['id'].toString(),
        authorId: _profile.id,
        authorName: _profile.name,
        text: trimmed,
        createdAt: DateTime.now().toIso8601String(),
      );

      final currentComments = _commentsByReport[reportId] ?? [];
      _commentsByReport[reportId] = [...currentComments, newComment];

      _reports = _reports.map((report) {
        if (report.id == reportId) {
          return report.copyWith(comments: report.comments + 1);
        }
        return report;
      }).toList();

      notifyListeners();
    }
  }

  Coordinates _randomizeCoordinates() {
    final random = Random();
    return Coordinates(
      lat: defaultLatLng.latitude + (random.nextDouble() - 0.5) * 0.03,
      lng: defaultLatLng.longitude + (random.nextDouble() - 0.5) * 0.03,
    );
  }

  Future<Report?> createReport({
    required String title,
    required String description,
    required String category,
    required String severity,
    required String location,
    Coordinates? coordinates,
    required List<String> images,
  }) async {
    if (!await checkSessionValidity()) return null;
    _isLoading = true;
    notifyListeners();

    try {
      final List<String> serverImageUrls = [];
      for (final localPath in images) {
        // Compress image to guarantee < 150KB size
        final compressedPath = await ImageUtils.compressImage(localPath);
        final serverUrl = await ApiService.uploadImage(compressedPath);
        if (serverUrl != null) {
          serverImageUrls.add(serverUrl);
        }
      }

      final coords = coordinates ?? _randomizeCoordinates();
      final rData = await ApiService.createReport(
        title: title,
        description: description,
        latitude: coords.lat,
        longitude: coords.lng,
        address: location,
        category: category,
        severity: severity,
        imageUrls: serverImageUrls,
      );

      if (rData != null) {
        final normalizedImageUrls = ApiService.normalizeImageUrls(serverImageUrls);
        final firstImage = normalizedImageUrls.isNotEmpty
            ? normalizedImageUrls.first
            : 'https://images.unsplash.com/photo-1539034629914-0e70a1243587?auto=format&fit=crop&w=1080&q=80';

        final newReport = Report(
          id: rData['id'].toString(),
          title: rData['title'],
          description: rData['description'],
          category: rData['category'],
          severity: rData['severity'],
          location: rData['address'] ?? '',
          image: firstImage,
          images: normalizedImageUrls.isNotEmpty ? normalizedImageUrls : [firstImage],
          likes: rData['likes_count'] ?? 0,
          comments: rData['comments_count'] ?? 0,
          views: 0,
          authorId: _profile.id,
          authorName: _profile.name,
          createdAt: DateTime.now().toIso8601String(),
          coordinates: coords,
          isLiked: false,
        );

        _reports = [newReport, ..._reports];
        _commentsByReport[newReport.id] = [];

        _isLoading = false;
        notifyListeners();
        return newReport;
      }
    } catch (e) {
      debugPrint('Error creando reporte en Provider: $e');
    }

    _isLoading = false;
    notifyListeners();
    return null;
  }

  Future<void> updateProfile({
    String? name,
    String? email,
    String? bio,
    String? location,
    double? latitude,
    double? longitude,
    bool? notificationsEnabled,
    double? notificationRadiusKm,
  }) async {
    if (!await checkSessionValidity()) return;
    final updatedData = await ApiService.updateProfile(
      fullName: name,
      email: email,
      bio: bio,
      location: location,
      latitude: latitude,
      longitude: longitude,
      notificationsEnabled: notificationsEnabled,
      notificationRadiusKm: notificationRadiusKm,
    );

    if (updatedData != null) {
      _profile = _profile.copyWith(
        name: updatedData['full_name'],
        email: updatedData['email'],
        bio: updatedData['bio'] ?? '',
        location: updatedData['location'] ?? '',
        latitude: (updatedData['latitude'] ?? _profile.latitude).toDouble(),
        longitude: (updatedData['longitude'] ?? _profile.longitude).toDouble(),
        notificationsEnabled: updatedData['notifications_enabled'] ?? true,
        notificationRadiusKm: (updatedData['notification_radius_km'] ?? 5.0).toDouble(),
      );

      _reports = _reports.map((report) {
        if (report.authorId == _profile.id) {
          return report.copyWith(authorName: _profile.name);
        }
        return report;
      }).toList();

      notifyListeners();
    }
  }

  Future<void> markAllNotificationsAsRead() async {
    if (!await checkSessionValidity()) return;
    final success = await ApiService.markAllNotificationsAsRead();
    if (success) {
      _activity = _activity.map((n) => n.copyWith(read: true)).toList();
      notifyListeners();
    }
  }

  Future<void> dismissNotification(String id) async {
    if (!await checkSessionValidity()) return;
    final int notifId = int.tryParse(id) ?? 0;
    if (notifId > 0) {
      final success = await ApiService.deleteNotification(notifId);
      if (success) {
        _activity = _activity.where((n) => n.id != id).toList();
        notifyListeners();
      }
    } else {
      _activity = _activity.where((n) => n.id != id).toList();
      notifyListeners();
    }
  }

  Future<void> readNotification(String id) async {
    if (!await checkSessionValidity()) return;
    final int notifId = int.tryParse(id) ?? 0;
    if (notifId > 0) {
      final success = await ApiService.markNotificationAsRead(notifId);
      if (success) {
        _activity = _activity.map((n) {
          if (n.id == id) {
            return n.copyWith(read: true);
          }
          return n;
        }).toList();
        notifyListeners();
      }
    } else {
      _activity = _activity.map((n) {
        if (n.id == id) {
          return n.copyWith(read: true);
        }
        return n;
      }).toList();
      notifyListeners();
    }
  }

  Future<void> _updateCurrentLocationOnServer() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );
      
      await ApiService.updateProfile(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (e) {
      debugPrint('Error updating startup location on server: $e');
    }
  }

  Future<void> dismissEmergency(String id) async {
    if (!_dismissedEmergencyIds.contains(id)) {
      _dismissedEmergencyIds.add(id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('dismissed_emergencies', _dismissedEmergencyIds);
      notifyListeners();
    }
  }

  Future<void> readEmergency(String id) async {
    if (!_readEmergencyIds.contains(id)) {
      _readEmergencyIds.add(id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('read_emergencies', _readEmergencyIds);
      notifyListeners();
    }
  }

  Future<void> markAllEmergenciesAsRead(List<String> ids) async {
    bool updated = false;
    for (final id in ids) {
      if (!_readEmergencyIds.contains(id)) {
        _readEmergencyIds.add(id);
        updated = true;
      }
    }
    if (updated) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('read_emergencies', _readEmergencyIds);
      notifyListeners();
    }
  }
}
