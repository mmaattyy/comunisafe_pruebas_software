import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/reputation_config.dart';
import '../config/utils.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/app_screen.dart';
import '../widgets/app_text_input.dart';
import '../widgets/empty_state.dart';
import 'report_detail_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;
  late String _draftName;
  late String _draftEmail;
  late String _draftBio;
  late String _draftLocation;

  @override
  void initState() {
    super.initState();
    final profile = Provider.of<AppDataProvider>(context, listen: false).profile;
    _draftName = profile.name;
    _draftEmail = profile.email;
    _draftBio = profile.bio;
    _draftLocation = profile.location;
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

  void _handleSave(AppDataProvider appData) {
    appData.updateProfile(
      name: _draftName.trim().isNotEmpty ? _draftName.trim() : null,
      email: _draftEmail.trim().isNotEmpty ? _draftEmail.trim() : null,
      bio: _draftBio.trim().isNotEmpty ? _draftBio.trim() : null,
      location: _draftLocation.trim().isNotEmpty ? _draftLocation.trim() : null,
    );
    setState(() {
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context);
    final profile = appData.profile;

    final myReports = appData.reports.where((report) => report.authorId == profile.id).toList();
    final reportCount = myReports.length;
    final commentCount = myReports.fold<int>(0, (sum, report) => sum + report.comments);
    final reactionCount = myReports.fold<int>(0, (sum, report) => sum + report.likes);

    final level = getReputation(reportCount);
    final nextLevel = reputationLevels.firstWhere(
      (item) => item.minReports == level.nextLevel,
      orElse: () => reputationLevels.first, // fallback, though null nextLevel handles it
    );

    final double progress = level.nextLevel != null
        ? ((reportCount - level.minReports) / (level.nextLevel! - level.minReports)).clamp(0.0, 1.0)
        : 1.0;

    return AppScreen(
      scrollable: true,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(Spacing.lg, Spacing.xxl, Spacing.lg, 88),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: level.gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tu perfil',
                      style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'ComuniSafe',
                      style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const SettingsScreen()),
                    );
                  },
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(LucideIcons.settings, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -64),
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
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 108,
                              height: 108,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: level.gradient,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(32),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _getInitials(profile.name),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            if (_isEditing)
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceMuted,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(LucideIcons.camera, color: colors.primary, size: 16),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: Spacing.md),
                        if (!_isEditing) ...[
                          Text(
                            profile.name,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: level.soft,
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(level.icon, color: level.color, size: 14),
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
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.map_pin, color: colors.textMuted, size: 15),
                              const SizedBox(width: 8),
                              Text(
                                profile.location,
                                style: TextStyle(color: colors.textMuted, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: Spacing.lg),
                          AppButton(
                            title: 'Editar perfil',
                            onPressed: () {
                              setState(() {
                                _draftName = profile.name;
                                _draftEmail = profile.email;
                                _draftLocation = profile.location;
                                _draftBio = profile.bio;
                                _isEditing = true;
                              });
                            },
                            icon: LucideIcons.pencil,
                            variant: 'secondary',
                          ),
                        ] else ...[
                          AppTextInput(
                            label: 'Nombre',
                            placeholder: 'Tu nombre',
                            value: _draftName,
                            capitalization: TextCapitalization.words,
                            onChanged: (val) => setState(() => _draftName = val),
                          ),
                          const SizedBox(height: Spacing.md),
                          AppTextInput(
                            label: 'Correo',
                            placeholder: 'tu@email.com',
                            value: _draftEmail,
                            onChanged: (val) => setState(() => _draftEmail = val),
                          ),
                          const SizedBox(height: Spacing.md),
                          AppTextInput(
                            label: 'Ubicación',
                            placeholder: 'Tu sector o comuna',
                            value: _draftLocation,
                            capitalization: TextCapitalization.words,
                            onChanged: (val) => setState(() => _draftLocation = val),
                          ),
                          const SizedBox(height: Spacing.md),
                          AppTextInput(
                            label: 'Biografía',
                            placeholder: 'Cuéntale a la comunidad quién eres',
                            value: _draftBio,
                            multiline: true,
                            capitalization: TextCapitalization.sentences,
                            onChanged: (val) => setState(() => _draftBio = val),
                          ),
                          const SizedBox(height: Spacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: AppButton(
                                  title: 'Guardar cambios',
                                  onPressed: () => _handleSave(appData),
                                ),
                              ),
                              const SizedBox(width: Spacing.sm),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _isEditing = false;
                                  });
                                },
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceMuted,
                                    borderRadius: BorderRadius.circular(AppRadius.lg),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(LucideIcons.x, color: colors.textMuted, size: 18),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Spacing.lg),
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
                    padding: const EdgeInsets.all(Spacing.lg),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: level.soft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              alignment: Alignment.center,
                              child: Icon(level.icon, color: level.color, size: 20),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'NIVEL COMUNITARIO',
                                    style: TextStyle(
                                      color: level.color,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    level.label,
                                    style: TextStyle(
                                      color: colors.text,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.md),
                        Text(
                          level.trustMessage,
                          style: TextStyle(color: colors.textMuted, fontSize: 14, height: 1.4),
                        ),
                        const SizedBox(height: Spacing.md),
                        Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: FractionallySizedBox(
                            widthFactor: progress,
                            alignment: Alignment.centerLeft,
                            child: Container(
                              color: level.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          level.nextLevel != null
                              ? '${max(level.nextLevel! - reportCount, 0)} reportes más para llegar a ${nextLevel.label}.'
                              : 'Ya alcanzaste el nivel máximo de reputación en el prototipo.',
                          style: TextStyle(color: colors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Spacing.lg),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Mis reportes',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: Spacing.md),
                  if (myReports.isNotEmpty)
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: myReports.length,
                      separatorBuilder: (context, index) => const SizedBox(height: Spacing.md),
                      itemBuilder: (context, index) {
                        final report = myReports[index];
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
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 74,
                                  height: 74,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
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
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        formatRelativeTime(report.createdAt),
                                        style: TextStyle(color: colors.textMuted, fontSize: 13),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Row(
                                            children: [
                                              Icon(LucideIcons.message_circle, color: colors.textMuted, size: 14),
                                              const SizedBox(width: 5),
                                              Text(
                                                '${report.comments}',
                                                style: TextStyle(color: colors.textMuted, fontSize: 12),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(width: Spacing.md),
                                          Row(
                                            children: [
                                              Icon(LucideIcons.shield_check, color: colors.textMuted, size: 14),
                                              const SizedBox(width: 5),
                                              Text(
                                                '${report.likes} reacciones',
                                                style: TextStyle(color: colors.textMuted, fontSize: 12),
                                              ),
                                            ],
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
                      title: 'Todavía no has publicado reportes',
                      description: 'Cuando crees tu primera publicación, aparecerá aquí como parte de tu actividad.',
                      icon: LucideIcons.pencil,
                    ),
                  const SizedBox(height: Spacing.xl),
                  GestureDetector(
                    onTap: () {
                      appData.logout();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(Spacing.lg),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDEAEA),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(LucideIcons.log_out, color: Color(0xFFD95050), size: 20),
                          ),
                          const SizedBox(width: Spacing.md),
                          const Text(
                            'Cerrar sesión',
                            style: TextStyle(
                              color: Color(0xFFD95050),
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
        ],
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
              style: TextStyle(color: colors.text, fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(color: colors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
