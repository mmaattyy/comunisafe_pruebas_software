import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/reputation_config.dart';
import '../config/utils.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_screen.dart';
import '../widgets/empty_state.dart';
import '../services/api_service.dart';
import '../models/report.dart';
import '../models/user_profile.dart';
import 'report_detail_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final String userId;

  const UserProfileScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  bool _loading = true;
  UserProfile? _userProfile;
  List<Report> _userReports = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final intId = int.tryParse(widget.userId) ?? 0;
    if (intId == 0) {
      setState(() {
        _loading = false;
        _errorMessage = 'Usuario no encontrado';
      });
      return;
    }

    try {
      final profileData = await ApiService.getUserProfile(intId);
      final reportsData = await ApiService.getUserReports(intId);

      if (profileData != null) {
        final profile = UserProfile(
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

        final List<Report> reports = reportsData.map<Report>((r) {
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
        }).toList();

        setState(() {
          _userProfile = profile;
          _userReports = reports;
          _loading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'No se pudo cargar el perfil del vecino.';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Ocurrió un error inesperado al cargar los datos.';
        _loading = false;
      });
    }
  }

  String _getInitials(String nameStr) {
    final parts = nameStr.trim().split(' ');
    if (parts.length >= 2) {
      final first = parts[0].isNotEmpty ? parts[0][0] : '';
      final second = parts[1].isNotEmpty ? parts[1][0] : '';
      return '$first$second'.toUpperCase();
    }
    return nameStr.isNotEmpty ? nameStr.substring(0, nameStr.length > 2 ? 2 : nameStr.length).toUpperCase() : '';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;

    if (_loading) {
      return Scaffold(
        backgroundColor: colors.background,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_errorMessage != null || _userProfile == null) {
      return Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.xl),
            child: EmptyState(
              title: _errorMessage ?? 'Perfil no disponible',
              description: 'No pudimos acceder a los datos de este vecino.',
              icon: LucideIcons.user,
              actionTitle: 'Volver',
              onAction: () => Navigator.pop(context),
            ),
          ),
        ),
      );
    }

    final profile = _userProfile!;
    final reportCount = _userReports.length;
    final commentCount = _userReports.fold<int>(0, (sum, report) => sum + report.comments);
    final reactionCount = _userReports.fold<int>(0, (sum, report) => sum + report.likes);
    final level = getReputation(reportCount);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: AppScreen(
          scrollable: true,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, 74),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: level.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(LucideIcons.arrow_left, color: Colors.white, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Text(
                      'Perfil del Vecino',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(Spacing.xl),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          boxShadow: appShadow(colors.primary, 0.12),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: level.gradient,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(28),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _getInitials(profile.name),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(height: Spacing.md),
                            Text(
                              profile.name,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colors.text,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: isDark ? level.softDark : level.soft,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: level.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(level.icon, color: level.color, size: 13),
                                  const SizedBox(width: 6),
                                  Text(
                                    level.label,
                                    style: TextStyle(
                                      color: level.color,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (profile.bio.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                profile.bio,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                            ],
                            if (profile.location.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(LucideIcons.map_pin, color: colors.textMuted, size: 14),
                                  const SizedBox(width: 8),
                                  Text(
                                    profile.location,
                                    style: TextStyle(color: colors.textMuted, fontSize: 13),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: Spacing.md),
                      Row(
                        children: [
                          _buildStatCard('Reportes', '$reportCount', colors),
                          const SizedBox(width: Spacing.sm),
                          _buildStatCard('Comentarios', '$commentCount', colors),
                          const SizedBox(width: Spacing.sm),
                          _buildStatCard('Reacciones', '$reactionCount', colors),
                        ],
                      ),
                      const SizedBox(height: Spacing.lg),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: Spacing.sm),
                        child: Text(
                          'PUBLICACIONES',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: Spacing.sm),
                      if (_userReports.isNotEmpty)
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _userReports.length,
                          separatorBuilder: (context, index) => const SizedBox(height: Spacing.md),
                          itemBuilder: (context, index) {
                            final report = _userReports[index];
                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ReportDetailScreen(reportId: report.id),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(Spacing.md),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(18),
                                        image: DecorationImage(
                                          image: NetworkImage(report.image),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: Spacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            report.title,
                                            style: TextStyle(
                                              color: colors.text,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            report.location,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: colors.textMuted, fontSize: 12),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Icon(LucideIcons.heart, color: colors.danger, size: 12),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${report.likes}',
                                                style: TextStyle(color: colors.textMuted, fontSize: 11),
                                              ),
                                              const SizedBox(width: 14),
                                              Icon(LucideIcons.message_square, color: colors.textMuted, size: 12),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${report.comments}',
                                                style: TextStyle(color: colors.textMuted, fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        )
                      else
                        EmptyState(
                          title: 'No ha publicado reportes todavía',
                          description: 'Este vecino aún no registra publicaciones activas en la comuna.',
                          icon: LucideIcons.file_text,
                        ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, AppColors colors) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(color: colors.text, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(color: colors.textMuted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
