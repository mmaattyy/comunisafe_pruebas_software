import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/category_config.dart';
import '../config/map_config.dart';
import '../models/report.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_screen.dart';
import '../widgets/empty_state.dart';

class ReportLocationMapScreen extends StatelessWidget {
  final String reportId;

  const ReportLocationMapScreen({Key? key, required this.reportId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context);

    Report? report;
    try {
      report = appData.reports.firstWhere((r) => r.id == reportId);
    } catch (_) {
      report = null;
    }

    if (report == null) {
      return Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.xl),
            child: EmptyState(
              title: 'No encontramos esta ubicación',
              description: 'El reporte ya no está disponible dentro del prototipo.',
              icon: LucideIcons.map_pin,
              actionTitle: 'Volver',
              onAction: () => Navigator.pop(context),
            ),
          ),
        ),
      );
    }

    if (report.coordinates == null) {
      return Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.xl),
            child: EmptyState(
              title: 'Este reporte no tiene coordenadas',
              description: 'Todavía no hay un punto exacto para mostrar en el mapa.',
              icon: LucideIcons.map_pin,
              actionTitle: 'Volver',
              onAction: () => Navigator.pop(context),
            ),
          ),
        ),
      );
    }

    final category = categoryConfig[report.category] ?? categoryConfig['Otros']!;
    final position = LatLng(report.coordinates!.lat, report.coordinates!.lng);

    return AppScreen(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    alignment: Alignment.center,
                    child: Icon(LucideIcons.arrow_left, color: colors.primary, size: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ubicación del reporte',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Punto exacto dentro del mapa interactivo',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: appShadow(colors.primary, 0.08),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Spacing.lg),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: category.soft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Icon(category.icon, color: category.color, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                report.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.text,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                report.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        FlutterMap(
                          options: MapOptions(
                            initialCenter: position,
                            initialZoom: focusedMapZoom,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.comunisafe.app',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: position,
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.bottomCenter,
                                  child: _buildMarkerWidget(report),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.94),
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.map_pin, color: colors.primary, size: 14),
                                const SizedBox(width: 6),
                                Text(
                                  'Reporte ubicado',
                                  style: TextStyle(
                                    color: colors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          right: 12,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.58),
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            child: const Text(
                              'CARTO / mapa base',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getMarkerColor(Report report) {
    if (report.severity == 'critico') return Colors.red;
    if (report.severity == 'urgente') return Colors.orange;
    final category = report.category;
    if (category == 'Basura') return Colors.brown;
    if (category == 'Luminarias') return Colors.amber;
    if (category == 'Calles') return Colors.blue;
    if (category == 'Animales') return Colors.purple;
    if (category == 'Seguridad') return Colors.deepOrange;
    return Colors.teal;
  }

  Widget _buildMarkerWidget(Report report) {
    final category = categoryConfig[report.category] ?? categoryConfig['Otros']!;
    final color = _getMarkerColor(report);

    const double circleSize = 36.0;
    const double tailSize = 10.0;
    const double iconSize = 18.0;

    return SizedBox(
      width: circleSize,
      height: circleSize + tailSize / 2,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: 0,
            child: Transform.rotate(
              angle: 3.14159265 / 4,
              child: Container(
                width: tailSize,
                height: tailSize,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.only(
                    bottomRight: Radius.circular(2),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 2,
                      offset: const Offset(1, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: circleSize,
            height: circleSize,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 3,
                  offset: const Offset(0, 1.5),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                category.icon,
                color: Colors.white,
                size: iconSize,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
