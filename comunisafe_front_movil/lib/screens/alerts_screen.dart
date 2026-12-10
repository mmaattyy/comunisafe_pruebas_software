import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/utils.dart';
import '../models/notification.dart';
import '../models/report.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_screen.dart';
import '../widgets/empty_state.dart';
import 'report_detail_screen.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({Key? key}) : super(key: key);

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String _activeTab = 'all'; // 'all' | 'emergencies' | 'activity'
  String? _expandedId;

  static const Coordinates _userLocation = Coordinates(lat: -38.737, lng: -72.591);

  IconData _getEmergencyIcon(String title, String category) {
    final t = title.toLowerCase();
    if (t.contains('incendio') || t.contains('humo')) {
      return LucideIcons.flame;
    }
    if (t.contains('robo') || category == 'Seguridad') {
      return LucideIcons.shield_alert;
    }
    if (category == 'Basura') {
      return LucideIcons.trash_2;
    }
    if (category == 'Animales') {
      return LucideIcons.paw_print;
    }
    if (category == 'Luminarias') {
      return LucideIcons.lightbulb;
    }
    return LucideIcons.triangle_alert;
  }

  void _toggleEmergency(String reportId, AppDataProvider appData) {
    appData.readEmergency(reportId);
    setState(() {
      _expandedId = _expandedId == reportId ? null : reportId;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context);

    // Emergencies from reports
    final emergencies = appData.reports.where((report) {
      return report.coordinates != null &&
          report.severity != 'normal' &&
          !appData.dismissedEmergencyIds.contains(report.id);
    }).toList();

    // Sort: critical first, then recent
    emergencies.sort((a, b) {
      if (a.severity == 'critico' && b.severity != 'critico') return -1;
      if (b.severity == 'critico' && a.severity != 'critico') return 1;
      return b.createdAt.compareTo(a.createdAt);
    });

    final criticalUnreadCount = emergencies
        .where((r) => r.severity == 'critico' && !appData.readEmergencyIds.contains(r.id))
        .length;

    final unreadActivityCount = appData.activity.where((n) => !n.read).length;
    final totalUnreadCount = criticalUnreadCount + unreadActivityCount;

    final showEmergencies = _activeTab == 'all' || _activeTab == 'emergencies';
    final showActivity = _activeTab == 'all' || _activeTab == 'activity';

    return AppScreen(
      scrollable: true,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(Spacing.lg),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: appShadow(colors.primary, 0.08),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(LucideIcons.bell, color: colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Alertas',
                              style: TextStyle(
                                color: colors.primary,
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Temuco · $totalUnreadCount novedades',
                              style: TextStyle(color: colors.textMuted, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (totalUnreadCount > 0)
                      GestureDetector(
                        onTap: () {
                          final unreadIds = emergencies
                              .where((r) => r.severity == 'critico' && !appData.readEmergencyIds.contains(r.id))
                              .map((r) => r.id)
                              .toList();
                          appData.markAllEmergenciesAsRead(unreadIds);
                          appData.markAllNotificationsAsRead();
                        },
                        child: Text(
                          'Marcar todo leido',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Spacing.md),
                Row(
                  children: [
                    _buildTabButton('all', 'Todas', totalUnreadCount, colors),
                    const SizedBox(width: 6),
                    _buildTabButton('emergencies', 'Emergencias', criticalUnreadCount, colors),
                    const SizedBox(width: 6),
                    _buildTabButton('activity', 'Actividad', unreadActivityCount, colors),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.xl),
          if (showEmergencies) ...[
            Text(
              'Reportes de emergencia',
              style: TextStyle(
                color: colors.text,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: Spacing.md),
            if (emergencies.isNotEmpty)
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: emergencies.length,
                separatorBuilder: (context, index) => const SizedBox(height: Spacing.md),
                itemBuilder: (context, index) {
                  final report = emergencies[index];
                  final icon = _getEmergencyIcon(report.title, report.category);
                  final distance = report.coordinates != null
                      ? calculateDistanceKm(_userLocation, report.coordinates!)
                      : 0.0;
                  final isExpanded = _expandedId == report.id;
                  final isRead = appData.readEmergencyIds.contains(report.id);

                  return Container(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: appShadow(colors.primary, 0.08),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            color: report.severity == 'critico' ? colors.danger : colors.warning,
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(Spacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: report.severity == 'critico'
                                              ? colors.danger
                                              : colors.warning,
                                          borderRadius: BorderRadius.circular(18),
                                        ),
                                        alignment: Alignment.center,
                                        child: Icon(icon, color: Colors.white, size: 22),
                                      ),
                                      const SizedBox(width: Spacing.md),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => _toggleEmergency(report.id, appData),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    report.severity == 'critico'
                                                        ? 'CRITICO'
                                                        : 'URGENTE',
                                                    style: TextStyle(
                                                      color: report.severity == 'critico'
                                                          ? colors.danger
                                                          : colors.warning,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    report.category,
                                                    style: TextStyle(
                                                      color: colors.textMuted,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                  if (!isRead) ...[
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration: BoxDecoration(
                                                        color: report.severity == 'critico'
                                                            ? colors.danger
                                                            : colors.warning,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                report.title,
                                                style: TextStyle(
                                                  color: colors.text,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                report.location,
                                                style: TextStyle(
                                                    color: colors.textMuted, fontSize: 13),
                                              ),
                                              const SizedBox(height: 10),
                                              Wrap(
                                                spacing: 14,
                                                runSpacing: 6,
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                children: [
                                                  Text(
                                                    distance < 1
                                                        ? '${(distance * 1000).round()} m de ti'
                                                        : '${distance.toStringAsFixed(1)} km de ti',
                                                    style: TextStyle(
                                                        color: colors.textMuted, fontSize: 12),
                                                  ),
                                                  Text(
                                                    formatRelativeTime(report.createdAt),
                                                    style: TextStyle(
                                                        color: colors.textMuted, fontSize: 12),
                                                  ),
                                                  Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(LucideIcons.eye,
                                                          color: colors.textMuted, size: 13),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        '${report.views}',
                                                        style: TextStyle(
                                                            color: colors.textMuted, fontSize: 12),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: () {
                                          appData.dismissEmergency(report.id);
                                        },
                                        child: Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: colors.surfaceMuted,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: Icon(LucideIcons.x,
                                              color: colors.textMuted, size: 15),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (isExpanded) ...[
                                    const SizedBox(height: Spacing.md),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(Spacing.md),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceMuted,
                                        borderRadius: BorderRadius.circular(AppRadius.md),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            report.description,
                                            style: TextStyle(
                                              color: colors.textMuted,
                                              fontSize: 14,
                                              height: 1.4,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => ReportDetailScreen(
                                                      reportId: report.id),
                                                ),
                                              );
                                            },
                                            child: Text(
                                              'Ver reporte completo',
                                              style: TextStyle(
                                                color: colors.primary,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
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
                title: 'Todo tranquilo por ahora',
                description: 'No hay reportes urgentes ni críticos activos cerca de tu zona.',
                icon: LucideIcons.circle_check,
              ),
          ],
          if (showActivity) ...[
            const SizedBox(height: Spacing.xl),
            Text(
              'Actividad en tus reportes',
              style: TextStyle(
                color: colors.text,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: Spacing.md),
            if (appData.activity.isNotEmpty)
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: appData.activity.length,
                separatorBuilder: (context, index) => const SizedBox(height: Spacing.md),
                itemBuilder: (context, index) {
                  final item = appData.activity[index];
                   IconData activeIcon = LucideIcons.heart;
                   if (item.type == 'comment' || item.type == 'new_comment') {
                     activeIcon = LucideIcons.message_circle;
                   } else if (item.type == 'verified') {
                     activeIcon = LucideIcons.circle_check;
                   } else if (item.type == 'critical_alert' || item.type == 'municipal_dispatch') {
                     activeIcon = LucideIcons.triangle_alert;
                   } else {
                     activeIcon = LucideIcons.heart;
                   }

                  return GestureDetector(
                    onTap: () {
                      appData.readNotification(item.id);
                    },
                    child: Opacity(
                      opacity: item.read ? 0.72 : 1.0,
                      child: Container(
                        padding: const EdgeInsets.all(Spacing.lg),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          boxShadow: appShadow(colors.primary, 0.08),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors.surfaceMuted,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              alignment: Alignment.center,
                              child: Icon(activeIcon, color: colors.primary, size: 20),
                            ),
                            const SizedBox(width: Spacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: TextStyle(
                                      color: colors.text,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.description,
                                    style: TextStyle(
                                      color: colors.textMuted,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    formatRelativeTime(item.createdAt),
                                    style: TextStyle(color: colors.textMuted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () {
                                appData.dismissNotification(item.id);
                              },
                              child: Icon(LucideIcons.x, color: colors.textMuted, size: 15),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              )
            else
              EmptyState(
                title: 'Sin actividad reciente',
                description: 'Aquí aparecerán los likes, comentarios y verificaciones de tus reportes.',
                icon: LucideIcons.bell,
              ),
          ],
          const SizedBox(height: 120),
        ],
      ),
    );
  }

  Widget _buildTabButton(String key, String label, int count, AppColors colors) {
    final active = _activeTab == key;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _activeTab = key;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? colors.primary : colors.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : colors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: active ? Colors.white.withOpacity(0.28) : colors.danger,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
