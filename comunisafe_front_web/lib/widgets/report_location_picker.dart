import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/map_config.dart';
import '../models/report.dart';
import '../providers/theme_provider.dart';
import '../services/geocoding_service.dart';

class ReportLocationValue {
  final String address;
  final Coordinates? coordinates;

  ReportLocationValue({required this.address, this.coordinates});
}

class ReportLocationPicker extends StatefulWidget {
  final ReportLocationValue value;
  final ValueChanged<ReportLocationValue> onChange;

  const ReportLocationPicker({
    Key? key,
    required this.value,
    required this.onChange,
  }) : super(key: key);

  @override
  State<ReportLocationPicker> createState() => _ReportLocationPickerState();
}

class _ReportLocationPickerState extends State<ReportLocationPicker> {
  final MapController _mapController = MapController();
  late TextEditingController _addressController;

  bool _isSearching = false;
  bool _isResolvingPoint = false;
  String? _searchError;
  List<AddressSuggestion> _suggestions = [];
  Timer? _debounceTimer;

  bool _skipNextSearch = false;

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController(text: widget.value.address);
  }

  @override
  void didUpdateWidget(covariant ReportLocationPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value.address != _addressController.text) {
      _addressController.text = widget.value.address;
    }
    if (oldWidget.value.coordinates == null && widget.value.coordinates != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusMap(LatLng(widget.value.coordinates!.lat, widget.value.coordinates!.lng));
        }
      });
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onAddressChanged(String query) {
    widget.onChange(
      ReportLocationValue(
        address: query,
        coordinates: query.trim().isEmpty ? null : widget.value.coordinates,
      ),
    );

    if (_skipNextSearch) {
      _skipNextSearch = false;
      return;
    }

    _debounceTimer?.cancel();
    if (query.trim().length < 3) {
      setState(() {
        _suggestions = [];
        _searchError = null;
        _isSearching = false;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 380), () async {
      setState(() {
        _isSearching = true;
        _searchError = null;
      });

      try {
        final results = await GeocodingService.searchAddressSuggestions(query);
        setState(() {
          _suggestions = results;
          _searchError = results.isEmpty
              ? 'No encontramos direcciones parecidas. Prueba con más detalle o usa el mapa.'
              : null;
        });
      } catch (_) {
        setState(() {
          _suggestions = [];
          _searchError =
              'No pudimos consultar direcciones ahora mismo. Puedes seguir marcando el punto desde el mapa.';
        });
      } finally {
        setState(() {
          _isSearching = false;
        });
      }
    });
  }

  void _focusMap(LatLng position) {
    _mapController.move(position, focusedMapZoom);
  }

  Future<void> _resolveMapPoint(LatLng position) async {
    setState(() {
      _isResolvingPoint = true;
      _searchError = null;
    });

    final coords = Coordinates(lat: position.latitude, lng: position.longitude);

    try {
      final suggestion = await GeocodingService.reverseGeocodeCoordinates(coords);
      _skipNextSearch = true;
      _addressController.text = suggestion.label;

      widget.onChange(
        ReportLocationValue(
          address: suggestion.label,
          coordinates: suggestion.coordinates,
        ),
      );

      setState(() {
        _suggestions = [];
        _searchError = null;
      });

      _focusMap(position);
    } catch (_) {
      _skipNextSearch = true;
      final coordsStr = '${coords.lat.toStringAsFixed(5)}, ${coords.lng.toStringAsFixed(5)}';
      _addressController.text = coordsStr;

      widget.onChange(
        ReportLocationValue(
          address: coordsStr,
          coordinates: coords,
        ),
      );

      setState(() {
        _suggestions = [];
        _searchError =
            'No pudimos traducir el punto a una calle exacta, pero el pin quedó guardado para que lo ajustes manualmente.';
      });
    } finally {
      setState(() {
        _isResolvingPoint = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;

    final LatLng initialLatLng = widget.value.coordinates != null
        ? LatLng(widget.value.coordinates!.lat, widget.value.coordinates!.lng)
        : defaultLatLng;



    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
          child: Text(
            'UBICACIÓN',
            style: TextStyle(
              color: colors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
        ),
        Container(
          constraints: const BoxConstraints(minHeight: 60),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: colors.border),
          ),
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: Row(
            children: [
              Icon(LucideIcons.map_pin, color: colors.primary.withOpacity(0.66), size: 20),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: TextField(
                  controller: _addressController,
                  onChanged: _onAddressChanged,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    hintText: 'Escribe la calle y el número o busca una referencia',
                    hintStyle: TextStyle(color: colors.textMuted.withOpacity(0.50)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: Spacing.md),
                  ),
                ),
              ),
              if (_isSearching)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.grey)),
                ),
            ],
          ),
        ),
        if (_suggestions.isNotEmpty || _searchError != null) ...[
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.border),
              boxShadow: appShadow(colors.primary, 0.06),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (_suggestions.isNotEmpty)
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _suggestions.length,
                    separatorBuilder: (context, index) => Divider(color: colors.border, height: 1),
                    itemBuilder: (context, index) {
                      final item = _suggestions[index];
                      return ListTile(
                        title: Text(
                          item.label,
                          style: TextStyle(color: colors.text, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        subtitle: item.details.isNotEmpty
                            ? Text(
                                item.details,
                                style: TextStyle(color: colors.textMuted, fontSize: 12),
                              )
                            : null,
                        onTap: () {
                          _addressController.text = item.label;
                          _skipNextSearch = true;
                          widget.onChange(
                            ReportLocationValue(
                              address: item.label,
                              coordinates: item.coordinates,
                            ),
                          );
                          setState(() {
                            _suggestions = [];
                            _searchError = null;
                          });
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) {
                              _focusMap(LatLng(item.coordinates.lat, item.coordinates.lng));
                            }
                          });
                        },
                      );
                    },
                  ),
                if (_searchError != null && _suggestions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: 14),
                    child: Text(
                      _searchError!,
                      style: TextStyle(color: colors.textMuted, fontSize: 13, height: 1.4),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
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
                padding: const EdgeInsets.all(Spacing.lg),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Marca la calle en el mapa',
                            style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mantén presionado el mapa para poner el pin.',
                            style: TextStyle(color: colors.textMuted, fontSize: 13, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.surfaceMuted,
                        foregroundColor: colors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onPressed: () => _focusMap(initialLatLng),
                      icon: const Icon(LucideIcons.crosshair, size: 14),
                      label: const Text(
                        'Enfocar',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 270,
                margin: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  color: isDark ? colors.backgroundAccent : const Color(0xFFEAF2F8),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: initialLatLng,
                        initialZoom: widget.value.coordinates != null ? focusedMapZoom : defaultMapZoom,
                        onTap: (tapPosition, point) => _resolveMapPoint(point),
                        onLongPress: (tapPosition, point) => _resolveMapPoint(point),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.comunisafe.app',
                        ),
                        if (widget.value.coordinates != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: LatLng(widget.value.coordinates!.lat, widget.value.coordinates!.lng),
                                width: 40,
                                height: 40,
                                child: Icon(
                                  LucideIcons.map_pin,
                                  color: colors.primary,
                                  size: 32,
                                ),
                              ),
                            ],
                          ),
                      ],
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
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                    if (_isResolvingPoint)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.72),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: const Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(Colors.white),
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Buscando la calle más cercana...',
                                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Spacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.value.address.trim().isNotEmpty
                          ? widget.value.address
                          : 'Todavía no has elegido una dirección para el reporte.',
                      style: TextStyle(color: colors.text, fontSize: 14, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.value.coordinates != null
                          ? 'El pin ya quedó guardado. Puedes corregir el texto manualmente sin perder la ubicación o volver a mover el marcador.'
                          : 'Primero busca una calle arriba o mantén presionado el mapa para fijar el punto exacto.',
                      style: TextStyle(color: colors.textMuted, fontSize: 12, height: 1.5),
                    ),
                    if (_searchError != null && widget.value.coordinates != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _searchError!,
                        style: TextStyle(color: colors.warning, fontSize: 12, height: 1.5),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
