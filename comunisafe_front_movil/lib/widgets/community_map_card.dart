import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/category_config.dart';
import '../config/utils.dart';
import '../config/map_config.dart';
import '../models/report.dart';
import '../providers/theme_provider.dart';
import 'bottom_sheet_modal.dart';

class CommunityMapCard extends StatefulWidget {
  final List<Report> reports;
  final Function(String) onOpenReport;

  const CommunityMapCard({
    Key? key,
    required this.reports,
    required this.onOpenReport,
  }) : super(key: key);

  @override
  State<CommunityMapCard> createState() => _CommunityMapCardState();
}

class _CommunityMapCardState extends State<CommunityMapCard> {
  final MapController _mapController = MapController();
  String _activeFilter = 'all'; // 'all' | 'critical' | 'urgent' | 'nearby'
  String? _selectedReportId;

  static const LatLng _userLocation = LatLng(-38.737, -72.591);

  List<Report> get _mapReports =>
      widget.reports.where((r) => r.coordinates != null).toList();

  int _getFilterCount(String filter) {
    if (filter == 'critical') {
      return _mapReports.where((r) => r.severity == 'critico').toList().length;
    }
    if (filter == 'urgent') {
      return _mapReports.where((r) => r.severity != 'normal').toList().length;
    }
    if (filter == 'nearby') {
      return _mapReports.where((r) {
        final dist = calculateDistanceKm(
          Coordinates(lat: _userLocation.latitude, lng: _userLocation.longitude),
          r.coordinates!,
        );
        return dist <= 1.6;
      }).toList().length;
    }
    return _mapReports.length;
  }

  List<Report> get _visibleReports {
    if (_activeFilter == 'critical') {
      return _mapReports.where((r) => r.severity == 'critico').toList();
    }
    if (_activeFilter == 'urgent') {
      return _mapReports.where((r) => r.severity != 'normal').toList();
    }
    if (_activeFilter == 'nearby') {
      return _mapReports.where((r) {
        final dist = calculateDistanceKm(
          Coordinates(lat: _userLocation.latitude, lng: _userLocation.longitude),
          r.coordinates!,
        );
        return dist <= 1.6;
      }).toList();
    }
    return _mapReports;
  }

  Report? get _selectedReport {
    try {
      return _visibleReports.firstWhere((r) => r.id == _selectedReportId);
    } catch (_) {
      return null;
    }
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

  Widget _buildMarkerWidget(Report report, bool isSelected) {
    final category = categoryConfig[report.category] ?? categoryConfig['Otros']!;
    final color = _getMarkerColor(report);

    final double circleSize = isSelected ? 36.0 : 28.0;
    final double tailSize = isSelected ? 10.0 : 8.0;
    final double iconSize = isSelected ? 18.0 : 14.0;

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

  void _focusVisibleReports() {
    final reports = _visibleReports;
    if (reports.isEmpty) return;

    if (reports.length == 1) {
      final coords = reports.first.coordinates!;
      _mapController.move(LatLng(coords.lat, coords.lng), 15.0);
      return;
    }

    double minLat = reports.first.coordinates!.lat;
    double maxLat = reports.first.coordinates!.lat;
    double minLng = reports.first.coordinates!.lng;
    double maxLng = reports.first.coordinates!.lng;

    for (var r in reports) {
      final c = r.coordinates!;
      if (c.lat < minLat) minLat = c.lat;
      if (c.lat > maxLat) maxLat = c.lat;
      if (c.lng < minLng) minLng = c.lng;
      if (c.lng > maxLng) maxLng = c.lng;
    }

    final centerLat = (minLat + maxLat) / 2;
    final centerLng = (minLng + maxLng) / 2;
    _mapController.move(LatLng(centerLat, centerLng), 13.0);
  }

  void _showReportListBottomSheet() {
    BottomSheetModal.show(
      context,
      title: 'Reportes del mapa',
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.45,
        ),
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: _visibleReports.length,
          separatorBuilder: (context, index) => const Divider(),
          itemBuilder: (context, index) {
            final r = _visibleReports[index];
            final dist = calculateDistanceKm(
              Coordinates(lat: _userLocation.latitude, lng: _userLocation.longitude),
              r.coordinates!,
            );
            return ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: r.severity == 'critico'
                      ? Colors.red[50]
                      : r.severity == 'urgente'
                          ? Colors.orange[50]
                          : Colors.blue[50],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  r.severity == 'critico'
                      ? LucideIcons.flame
                      : r.severity == 'urgente'
                          ? LucideIcons.shield_alert
                          : LucideIcons.sparkles,
                  color: r.severity == 'critico'
                      ? Colors.red
                      : r.severity == 'urgente'
                          ? Colors.orange
                          : Colors.blue,
                ),
              ),
              title: Text(
                r.title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(r.location),
              trailing: Text('${dist} km'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedReportId = r.id;
                });
                _focusSelectedReport(r);
              },
            );
          },
        ),
      ),
    );
  }

  void _focusSelectedReport(Report r) {
    _mapController.move(LatLng(r.coordinates!.lat, r.coordinates!.lng), 15.5);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;

    final selected = _selectedReport;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: appShadow(colors.primary, 0.08),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.lg, Spacing.lg, Spacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(LucideIcons.map_pin, color: colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mapa de reportes',
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Resumen rápido del barrio. El detalle vive en popup.',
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
                const SizedBox(height: Spacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.surfaceMuted,
                        foregroundColor: colors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      onPressed: _showReportListBottomSheet,
                      child: const Text(
                        'Lista',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.surfaceMuted,
                        foregroundColor: colors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      onPressed: _focusVisibleReports,
                      icon: const Icon(LucideIcons.crosshair, size: 14),
                      label: const Text(
                        'Enfocar',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('all', 'Todos', colors),
                      _buildFilterChip('critical', 'Críticos', colors),
                      _buildFilterChip('urgent', 'Urgentes', colors),
                      _buildFilterChip('nearby', 'Cerca', colors),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 240,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _userLocation,
                    initialZoom: defaultMapZoom,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.comunisafe.app',
                    ),
                    MarkerLayer(
                      markers: _visibleReports.map((report) {
                        final isSel = report.id == _selectedReportId;
                        return Marker(
                          point: LatLng(report.coordinates!.lat, report.coordinates!.lng),
                          width: 48,
                          height: 48,
                          alignment: Alignment.bottomCenter,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedReportId = report.id;
                              });
                            },
                            child: _buildMarkerWidget(report, isSel),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      '${_visibleReports.length} puntos visibles',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                if (selected != null) ...[
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.all(Spacing.md),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.96),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        boxShadow: appShadow(colors.primary, 0.12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    selected.severity == 'critico'
                                        ? LucideIcons.flame
                                        : selected.severity == 'urgente'
                                            ? LucideIcons.shield_alert
                                            : LucideIcons.sparkles,
                                    color: selected.severity == 'critico'
                                        ? colors.danger
                                        : selected.severity == 'urgente'
                                            ? colors.warning
                                            : colors.primary,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    selected.severity == 'critico'
                                        ? 'Atención inmediata'
                                        : selected.severity == 'urgente'
                                            ? 'Punto urgente'
                                            : 'Punto seleccionado',
                                    style: TextStyle(
                                      color: selected.severity == 'critico'
                                          ? colors.danger
                                          : selected.severity == 'urgente'
                                              ? colors.warning
                                              : colors.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${calculateDistanceKm(_userLocation.toCoordinates(), selected.coordinates!)} km de ti',
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            selected.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF1E2937),
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            selected.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF627287),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colors.surfaceMuted,
                                    foregroundColor: colors.primary,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(AppRadius.pill),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _selectedReportId = null;
                                    });
                                  },
                                  child: const Text(
                                    'Ocultar',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colors.primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(AppRadius.pill),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  onPressed: () => widget.onOpenReport(selected.id),
                                  child: const Text(
                                    'Abrir reporte',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Toca un marcador para verlo rápido. Si quieres comparar puntos, abre la lista.',
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.surfaceMuted,
                    foregroundColor: colors.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  onPressed: _showReportListBottomSheet,
                  child: const Text(
                    'Ver lista',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String key, String label, AppColors colors) {
    final active = _activeFilter == key;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeFilter = key;
          _selectedReportId = null;
        });
        _focusVisibleReports();
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active ? colors.primary : colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : colors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: active
                    ? Colors.white.withOpacity(0.22)
                    : colors.backgroundAccent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_getFilterCount(key)}',
                style: TextStyle(
                  color: active ? Colors.white : colors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension LatLngConversion on LatLng {
  Coordinates toCoordinates() {
    return Coordinates(lat: latitude, lng: longitude);
  }
}
