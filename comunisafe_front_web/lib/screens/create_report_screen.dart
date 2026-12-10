import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/utils.dart';
import '../config/category_config.dart';
import '../config/severity_config.dart';
import '../models/mock_data.dart';
import '../models/report.dart';
import '../services/geocoding_service.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/app_screen.dart';
import '../widgets/app_text_input.dart';
import '../widgets/report_location_picker.dart';
import 'report_detail_screen.dart';

class CreateReportScreen extends StatefulWidget {
  const CreateReportScreen({Key? key}) : super(key: key);

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _picker = ImagePicker();
  String _title = '';
  String _description = '';
  String _selectedCategory = 'Basura';
  String _severity = 'normal';
  List<String> _images = [];
  ReportLocationValue _locationValue = ReportLocationValue(address: '', coordinates: null);

  String? _submittedReportId;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final coords = Coordinates(lat: position.latitude, lng: position.longitude);

      // Reverse geocode to get a readable address
      final suggestion = await GeocodingService.reverseGeocodeCoordinates(coords);
      
      if (mounted) {
        setState(() {
          _locationValue = ReportLocationValue(
            address: suggestion.label,
            coordinates: coords,
          );
        });
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
    }
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  Future<void> _showImageSourceDialog() async {
    final colors = Provider.of<ThemeProvider>(context, listen: false).isDark ? darkColors : lightColors;
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Añadir fotos (Máx. 5)',
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: Spacing.md),
                ListTile(
                  leading: Icon(LucideIcons.camera, color: colors.primary),
                  title: Text(
                    'Tomar foto (Cámara)',
                    style: TextStyle(color: colors.text, fontWeight: FontWeight.w700),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickFromCamera();
                  },
                ),
                Divider(color: colors.border),
                ListTile(
                  leading: Icon(LucideIcons.image, color: colors.primary),
                  title: Text(
                    'Elegir de la galería',
                    style: TextStyle(color: colors.text, fontWeight: FontWeight.w700),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickFromGallery();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickFromCamera() async {
    if (_images.length >= 5) {
      _showMaxImagesAlert();
      return;
    }
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (file != null) {
        setState(() {
          _images.add(file.path);
        });
      }
    } catch (_) {
      showCustomSnackBar(
        context,
        message: 'No pudimos abrir la cámara.',
        variant: 'error',
      );
    }
  }

  Future<void> _pickFromGallery() async {
    if (_images.length >= 5) {
      _showMaxImagesAlert();
      return;
    }
    try {
      final List<XFile> pickedFiles = await _picker.pickMultiImage(
        imageQuality: 80,
      );
      if (pickedFiles.isNotEmpty) {
        setState(() {
          final int availableSlots = 5 - _images.length;
          _images.addAll(
            pickedFiles.map((file) => file.path).take(availableSlots),
          );
        });
      }
    } catch (_) {
      showCustomSnackBar(
        context,
        message: 'No pudimos abrir la galería.',
        variant: 'error',
      );
    }
  }

  void _showMaxImagesAlert() {
    showCustomSnackBar(
      context,
      message: 'Ya has alcanzado el límite de 5 fotos.',
      variant: 'warning',
    );
  }

  Future<void> _handleSubmit(AppDataProvider appData) async {
    if (_title.trim().isEmpty || _description.trim().isEmpty || _locationValue.address.trim().isEmpty) {
      showCustomSnackBar(
        context,
        message: 'Completa título, descripción y ubicación antes de publicar.',
        variant: 'warning',
      );
      return;
    }

    final createdReport = await appData.createReport(
      title: _title.trim(),
      description: _description.trim(),
      category: _selectedCategory,
      severity: _severity,
      location: _locationValue.address.trim(),
      coordinates: _locationValue.coordinates,
      images: _images,
    );

    if (createdReport == null) {
      if (mounted) {
        showCustomSnackBar(
          context,
          message: 'No se pudo publicar el reporte. Verifica tu conexión a internet.',
          variant: 'error',
        );
      }
      return;
    }

    if (mounted) {
      showCustomSnackBar(
        context,
        message: '¡Reporte publicado con éxito!',
        variant: 'success',
      );
      setState(() {
        _submittedReportId = createdReport.id;
      });
    }

    _navigationTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) {
        // Reset the screen state so it's clean when the user comes back
        setState(() {
          _submittedReportId = null;
          _title = '';
          _description = '';
          _images = [];
          _locationValue = ReportLocationValue(address: '', coordinates: null);
          _selectedCategory = 'Basura';
          _severity = 'normal';
        });

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReportDetailScreen(reportId: createdReport.id),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context, listen: false);
    final myReportsCount = appData.reports.where((r) => r.authorId == appData.profile.id).length;
    final isNewNeighbor = myReportsCount < 4;

    if (_submittedReportId != null) {
      return AppScreen(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Center(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Spacing.xxl),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: appShadow(colors.primary, 0.12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Icon(LucideIcons.circle_check_big, color: colors.success, size: 44),
                ),
                const SizedBox(height: Spacing.md),
                Text(
                  'Reporte publicado',
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: Spacing.sm),
                Text(
                  'Tu reporte ya quedó visible para la comunidad. Ahora te llevamos al detalle.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AppScreen(
      scrollable: true,
      padding: const EdgeInsets.all(Spacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nuevo reporte',
            style: TextStyle(color: colors.primary, fontSize: 28, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            'Comparte lo que está pasando de la forma más clara y rápida posible.',
            style: TextStyle(color: colors.textMuted, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: Spacing.lg),
          GestureDetector(
            onTap: _showImageSourceDialog,
            child: Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: colors.border),
                boxShadow: appShadow(colors.primary, 0.06),
              ),
              clipBehavior: Clip.antiAlias,
              child: _images.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(Spacing.xl),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: colors.primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Icon(LucideIcons.camera, color: colors.primary, size: 22),
                          ),
                          const SizedBox(width: Spacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Agregar fotos',
                                  style: TextStyle(
                                    color: colors.text,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Hasta 5 imágenes. La primera será la portada.',
                                  style: TextStyle(color: colors.textMuted, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          Icon(LucideIcons.plus, color: colors.primary, size: 18),
                        ],
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(Spacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 190,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                Image.file(
                                  File(_images[0]),
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                                Positioned(
                                  top: 12,
                                  left: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.55),
                                      borderRadius: BorderRadius.circular(AppRadius.pill),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(LucideIcons.star, color: Color(0xFFFFD971), size: 13),
                                        SizedBox(width: 6),
                                        Text(
                                          'Portada',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: Spacing.sm),
                          Wrap(
                            spacing: Spacing.sm,
                            runSpacing: Spacing.sm,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ..._images.asMap().entries.map((entry) {
                                final index = entry.key;
                                final imagePath = entry.value;
                                return SizedBox(
                                  width: 64,
                                  height: 64,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(18),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: Image.file(
                                          File(imagePath),
                                          width: double.infinity,
                                          height: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Positioned(
                                        top: -4,
                                        right: -4,
                                        child: GestureDetector(
                                          onTap: () {
                                            setState(() {
                                              _images.removeAt(index);
                                            });
                                          },
                                          child: Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              color: colors.surface,
                                              shape: BoxShape.circle,
                                              boxShadow: appShadow(Colors.black, 0.1),
                                            ),
                                            alignment: Alignment.center,
                                            child: Icon(LucideIcons.x, color: colors.textMuted, size: 14),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              if (_images.length < 5)
                                GestureDetector(
                                  onTap: _showImageSourceDialog,
                                  child: Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: colors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: colors.border),
                                    ),
                                    child: Icon(
                                      LucideIcons.plus,
                                      color: colors.primary,
                                      size: 20,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(height: Spacing.lg),
          AppTextInput(
            label: 'Título',
            placeholder: 'Ej. Bache peligroso frente al colegio',
            value: _title,
            onChanged: (val) {
              setState(() {
                _title = val;
              });
            },
            capitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: Spacing.lg),
          Padding(
            padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Text(
              'CATEGORÍA',
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: categoriesList.map((cat) {
              final config = categoryConfig[cat] ?? categoryConfig['Otros']!;
              final active = _selectedCategory == cat;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedCategory = cat;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: active
                        ? config.color
                        : (isDark ? config.softDark : config.soft),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        config.icon,
                        color: active ? Colors.white : config.color,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        cat,
                        style: TextStyle(
                          color: active ? Colors.white : config.color,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: Spacing.lg),
          Padding(
            padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Text(
              'URGENCIA',
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              children: (severityConfig.keys).map((option) {
                final item = severityConfig[option]!;
                final active = _severity == option;
                final isOptionLocked = option == 'critico' && isNewNeighbor;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (isOptionLocked) {
                        showCustomSnackBar(
                          context,
                          message: 'La urgencia Crítica se desbloquea al ser Vecino Activo (mínimo 4 reportes).',
                          variant: 'warning',
                        );
                      } else {
                        setState(() {
                          _severity = option;
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        color: active ? item.color : colors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isOptionLocked ? LucideIcons.lock : item.icon,
                            color: active
                                ? Colors.white
                                : (isOptionLocked
                                    ? colors.textMuted.withOpacity(0.4)
                                    : colors.textMuted),
                            size: 16,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.label,
                            style: TextStyle(
                              color: active
                                  ? Colors.white
                                  : (isOptionLocked
                                      ? colors.textMuted.withOpacity(0.4)
                                      : colors.textMuted),
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          if (isOptionLocked) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Bloqueado',
                              style: TextStyle(
                                color: colors.textMuted.withOpacity(0.4),
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: Spacing.lg),
          AppTextInput(
            label: 'Descripción',
            placeholder: 'Cuéntale a tus vecinos qué está pasando y por qué es importante.',
            value: _description,
            onChanged: (val) {
              setState(() {
                _description = val;
              });
            },
            multiline: true,
            capitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: Spacing.lg),
          ReportLocationPicker(
            value: _locationValue,
            onChange: (val) {
              setState(() {
                _locationValue = val;
              });
            },
          ),
          const SizedBox(height: Spacing.xl),
          AppButton(
            title: _severity == 'critico'
                ? 'Publicar y alertar vecinos'
                : _severity == 'urgente'
                    ? 'Publicar reporte urgente'
                    : 'Publicar reporte',
            onPressed: () => _handleSubmit(appData),
            icon: LucideIcons.send,
            variant: _severity == 'critico' ? 'danger' : 'primary',
          ),
          const SizedBox(height: 120),
        ],
      ),
    );
  }
}
