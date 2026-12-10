import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/utils.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double? _localRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final isDark = theme.isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context);
    final profile = appData.profile;

    final double currentRadius = _localRadius ?? profile.notificationRadiusKm;
    final bool enabled = profile.notificationsEnabled;

    return AppScreen(
      scrollable: true,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Configuración',
                    style: TextStyle(color: colors.primary, fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    'Ajustes básicos del prototipo',
                    style: TextStyle(color: colors.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: Spacing.xl),
          _buildSectionHeader('APARIENCIA', colors),
          const SizedBox(height: Spacing.md),
          _buildSettingsRow(
            icon: isDark ? LucideIcons.moon : LucideIcons.sun,
            title: 'Modo oscuro',
            description: 'Cambia entre una visual clara y una visual más nocturna.',
            colors: colors,
            onTap: () {
              theme.toggleTheme();
              showCustomSnackBar(
                context,
                message: theme.isDark ? 'Modo oscuro activado' : 'Modo claro activado',
                variant: 'info',
              );
            },
            toggleValue: isDark,
          ),
          const SizedBox(height: Spacing.xl),
          _buildSectionHeader('NOTIFICACIONES', colors),
          const SizedBox(height: Spacing.md),
          _buildSettingsRow(
            icon: LucideIcons.bell,
            title: 'Notificaciones push',
            description: 'Recibe alertas cuando aparezcan reportes importantes cerca de ti.',
            colors: colors,
            onTap: () async {
              final newValue = !profile.notificationsEnabled;
              if (newValue) {
                final granted = await appData.requestNotificationPermission();
                if (!granted) {
                  if (!context.mounted) return;
                  showCustomSnackBar(
                    context,
                    message: 'Permiso de notificaciones denegado. Actívalo en la configuración de tu teléfono.',
                    variant: 'error',
                  );
                  return;
                }
              }
              await appData.updateProfile(
                notificationsEnabled: newValue,
              );
              if (!context.mounted) return;
              showCustomSnackBar(
                context,
                message: newValue 
                    ? 'Notificaciones de reportes habilitadas' 
                    : 'Notificaciones deshabilitadas',
                variant: 'info',
              );
            },
            toggleValue: enabled,
          ),
          const SizedBox(height: Spacing.md),
          Opacity(
            opacity: enabled ? 1.0 : 0.55,
            child: Container(
              padding: const EdgeInsets.all(Spacing.lg),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Radio para reportes Críticos/Urgentes',
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        currentRadius >= 1.0
                            ? '${currentRadius.toStringAsFixed(1)} km'
                            : '${(currentRadius * 1000).toStringAsFixed(0)} m',
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    enabled 
                        ? 'Recibir alertas de reportes CRÍTICOS o URGENTES dentro de esta distancia desde tu ubicación.'
                        : 'Habilita las notificaciones push arriba para poder ajustar el radio.',
                    style: TextStyle(color: colors.textMuted, fontSize: 13, height: 1.45),
                  ),
                  const SizedBox(height: Spacing.sm),
                  Slider(
                    value: currentRadius,
                    min: 0.1,
                    max: 50.0,
                    divisions: 499,
                    activeColor: colors.primary,
                    inactiveColor: colors.border,
                    onChanged: enabled
                        ? (val) {
                            setState(() {
                              _localRadius = val;
                            });
                          }
                        : null,
                    onChangeEnd: enabled
                        ? (val) async {
                            await appData.updateProfile(notificationRadiusKm: val);
                            if (!context.mounted) return;
                            showCustomSnackBar(
                              context,
                              message: 'Radio de cobertura para reportes críticos guardado con éxito',
                              variant: 'success',
                            );
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Spacing.xl),
          _buildSectionHeader('PRIVACIDAD Y SOPORTE', colors),
          const SizedBox(height: Spacing.md),
          _buildSettingsRow(
            icon: LucideIcons.lock,
            title: 'Privacidad',
            description: 'Tu información sensible no se comparte en este prototipo.',
            colors: colors,
          ),
          const SizedBox(height: Spacing.md),
          _buildSettingsRow(
            icon: LucideIcons.circle_question_mark,
            title: 'Ayuda',
            description: 'Centro de ayuda, preguntas frecuentes y guía de uso.',
            colors: colors,
          ),
          const SizedBox(height: Spacing.md),
          _buildSettingsRow(
            icon: LucideIcons.info,
            title: 'Acerca de',
            description: 'Versión 1.0.0 · prototipo de presentación',
            colors: colors,
          ),
          const SizedBox(height: Spacing.xl),
          Center(
            child: Column(
              children: [
                Text(
                  'ComuniSafe v1.0.0',
                  style: TextStyle(color: colors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hecho con foco en comunidad, claridad y confianza.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.xxl),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String label, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: TextStyle(
          color: colors.textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildSettingsRow({
    required IconData icon,
    required String title,
    required String description,
    required AppColors colors,
    VoidCallback? onTap,
    bool? toggleValue,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(Spacing.lg),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: colors.primary, size: 20),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: colors.text, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(color: colors.textMuted, fontSize: 13, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Spacing.md),
            if (toggleValue != null)
              Switch.adaptive(
                value: toggleValue,
                activeColor: colors.primary,
                onChanged: (val) {
                  if (onTap != null) onTap();
                },
              )
            else
              Icon(LucideIcons.chevron_right, color: colors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }
}
