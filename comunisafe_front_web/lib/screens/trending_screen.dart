import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import 'package:latlong2/latlong.dart';
import '../config/colors.dart';
import '../config/category_config.dart';
import '../config/severity_config.dart';
import '../config/utils.dart';
import '../models/mock_data.dart';
import '../models/report.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_screen.dart';
import '../widgets/empty_state.dart';
import '../widgets/image_carousel.dart';
import 'report_detail_screen.dart';

class TrendingScreen extends StatefulWidget {
  const TrendingScreen({Key? key}) : super(key: key);

  @override
  State<TrendingScreen> createState() => _TrendingScreenState();
}

class _TrendingScreenState extends State<TrendingScreen> {
  String _activeTab = 'attention'; // 'attention' | 'recent' | 'nearby'

  static const LatLng _userLocation = LatLng(-38.737, -72.591);

  int _getSeverityWeight(Report report) {
    if (report.severity == 'critico') return 3;
    if (report.severity == 'urgente') return 2;
    return 1;
  }

  double _getDistance(Report report) {
    if (report.coordinates == null) return double.infinity;
    return calculateDistanceKm(
      Coordinates(lat: _userLocation.latitude, lng: _userLocation.longitude),
      report.coordinates!,
    );
  }

  List<Report> _getSortedReports(List<Report> reports) {
    final list = List<Report>.from(reports);
    if (_activeTab == 'recent') {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else if (_activeTab == 'nearby') {
      list.sort((a, b) {
        final distA = _getDistance(a);
        final distB = _getDistance(b);
        final cmp = distA.compareTo(distB);
        if (cmp != 0) return cmp;
        return _getSeverityWeight(b).compareTo(_getSeverityWeight(a));
      });
    } else {
      // 'attention' priority
      list.sort((a, b) {
        final wA = _getSeverityWeight(a);
        final wB = _getSeverityWeight(b);
        final cmp = wB.compareTo(wA);
        if (cmp != 0) return cmp;
        return b.createdAt.compareTo(a.createdAt);
      });
    }
    return list;
  }

  String _getHeroLabel() {
    if (_activeTab == 'recent') return 'Recién reportado';
    if (_activeTab == 'nearby') return 'Cerca de ti';
    return 'Prioridad actual';
  }

  String _getDistanceLabel(Report report) {
    if (report.coordinates == null) return 'Ubicación disponible';
    final dist = _getDistance(report);
    if (dist < 1) {
      return '${(dist * 1000).round()} m de ti';
    }
    return '${dist.toStringAsFixed(1)} km de ti';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context);

    final sortedReports = _getSortedReports(appData.reports);
    final topReport = sortedReports.isNotEmpty ? sortedReports.first : null;

    final urgentCount =
        appData.reports.where((report) => report.severity != 'normal').length;
    final criticalCount =
        appData.reports.where((report) => report.severity == 'critico').length;

    // Calculate category ranking
    final Map<String, int> catCounts = {};
    for (var r in appData.reports) {
      catCounts[r.category] = (catCounts[r.category] ?? 0) + 1;
    }

    final sortedCatCounts = catCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topCategoryName =
        sortedCatCounts.isNotEmpty ? sortedCatCounts.first.key : null;
    final topCategoryCount =
        sortedCatCounts.isNotEmpty ? sortedCatCounts.first.value : 0;
    final activeCategoryCount = sortedCatCounts.length;

    final topCategoryStyle = topCategoryName != null
        ? categoryConfig[topCategoryName]
        : null;

    final briefingItems = [
      _BriefingItem(
        label: 'Urgentes',
        value: '$urgentCount',
        detail: 'para revisar',
        icon: LucideIcons.triangle_alert,
      ),
      _BriefingItem(
        label: 'Críticos',
        value: '$criticalCount',
        detail: 'alta prioridad',
        icon: LucideIcons.siren,
      ),
      _BriefingItem(
        label: 'Tema líder',
        value: topCategoryName ?? 'Sin datos',
        detail: topCategoryName != null ? '$topCategoryCount reportes' : 'sin actividad',
        icon: topCategoryStyle?.icon ?? LucideIcons.sparkles,
      ),
    ];

    return AppScreen(
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.sm),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.primary, colors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(LucideIcons.zap, color: Color(0xFFFFF4A8), size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Tendencias',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: briefingItems.map((item) {
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: 146,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Colors.white.withOpacity(0.12)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(item.icon, color: Colors.white, size: 12),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.84),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Flexible(
                                  child: Text(
                                    item.value,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    item.detail,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.72),
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    boxShadow: appShadow(colors.primary, 0.08),
                  ),
                  child: Row(
                    children: [
                      _buildTabButton('attention', 'Atención ahora', colors),
                      _buildTabButton('recent', 'Recientes', colors),
                      _buildTabButton('nearby', 'Cerca de ti', colors),
                    ],
                  ),
                ),
                const SizedBox(height: Spacing.xl),
                if (topReport != null) ...[
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ReportDetailScreen(reportId: topReport.id),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        boxShadow: appShadow(colors.primary, 0.12),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              ImageCarousel(images: topReport.images, height: 252),
                              Container(
                                height: 252,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.transparent, Colors.black.withOpacity(0.84)],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 14,
                                left: 14,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8D45B),
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(LucideIcons.compass, color: Color(0xFF8B5B00), size: 15),
                                      const SizedBox(width: 6),
                                      Text(
                                        _getHeroLabel(),
                                        style: const TextStyle(
                                          color: Color(0xFF8B5B00),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 14,
                                right: 14,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: topReport.severity == 'critico'
                                        ? const Color(0xFFD95050)
                                        : topReport.severity == 'urgente'
                                            ? const Color(0xFFE58B3C)
                                            : const Color(0xFF33A36B),
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                  ),
                                  child: Text(
                                    severityConfig[topReport.severity]!.label.toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 18,
                                right: 18,
                                bottom: 18,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      topReport.title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      topReport.location,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      topReport.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 14,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.16),
                                            borderRadius: BorderRadius.circular(AppRadius.pill),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(LucideIcons.clock, color: Colors.white, size: 14),
                                              const SizedBox(width: 6),
                                              Text(
                                                formatRelativeTime(topReport.createdAt),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.16),
                                            borderRadius: BorderRadius.circular(AppRadius.pill),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(LucideIcons.map_pin, color: Colors.white, size: 14),
                                              const SizedBox(width: 6),
                                              Text(
                                                _getDistanceLabel(topReport),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else
                  EmptyState(
                    title: 'Todavía no hay tendencias',
                    description: 'A medida que aparezcan reportes, aquí verás qué temas requieren atención.',
                    icon: LucideIcons.trending_up,
                  ),
                const SizedBox(height: Spacing.xl),
                Row(
                  children: [
                    Icon(LucideIcons.sparkles, color: colors.primary, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Casos para seguir',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: sortedReports.map((report) {
                      final category = categoryConfig[report.category] ?? categoryConfig['Otros']!;
                      final severity = severityConfig[report.severity]!;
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
                          margin: const EdgeInsets.only(right: Spacing.md),
                          width: 226,
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            boxShadow: appShadow(colors.primary, 0.08),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ImageCarousel(images: report.images, height: 132),
                              Padding(
                                padding: const EdgeInsets.all(Spacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: isDark ? category.softDark : category.soft,
                                            borderRadius: BorderRadius.circular(AppRadius.pill),
                                          ),
                                          child: Text(
                                            report.category,
                                            style: TextStyle(
                                              color: category.color,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: isDark ? severity.softDark : severity.soft,
                                            borderRadius: BorderRadius.circular(AppRadius.pill),
                                          ),
                                          child: Text(
                                            severity.label,
                                            style: TextStyle(
                                              color: severity.color,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      report.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: colors.text,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      report.location,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: colors.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: Spacing.md),
                                    Row(
                                      children: [
                                        Icon(LucideIcons.clock, color: colors.textMuted, size: 14),
                                        const SizedBox(width: 5),
                                        Text(
                                          formatRelativeTime(report.createdAt),
                                          style: TextStyle(
                                            color: colors.textMuted,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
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
                    }).toList(),
                  ),
                ),
                const SizedBox(height: Spacing.xl),
                Row(
                  children: [
                    Icon(LucideIcons.chart_bar_increasing, color: colors.primary, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Temas activos',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.md),
                Container(
                  padding: const EdgeInsets.all(Spacing.lg),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    boxShadow: appShadow(colors.primary, 0.08),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hay $activeCategoryCount temas distintos moviendo a la comunidad en este momento.',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: Spacing.md),
                      ...sortedCatCounts.map((entry) {
                        final catName = entry.key;
                        final count = entry.value;
                        final category = categoryConfig[catName] ?? categoryConfig['Otros']!;
                        final double percentage = count / max(1, appData.reports.length);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: Spacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(category.icon, color: category.color, size: 15),
                                      const SizedBox(width: 8),
                                      Text(
                                        catName,
                                        style: TextStyle(
                                          color: colors.text,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '$count reportes',
                                    style: TextStyle(
                                      color: category.color,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                height: 10,
                                decoration: BoxDecoration(
                                  color: colors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(AppRadius.pill),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: FractionallySizedBox(
                                  widthFactor: percentage,
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: category.color,
                                      borderRadius: BorderRadius.circular(AppRadius.pill),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String key, String label, AppColors colors) {
    final active = _activeTab == key;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _activeTab = key;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? colors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : colors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _BriefingItem {
  final String label;
  final String value;
  final String detail;
  final IconData icon;

  _BriefingItem({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
  });
}
