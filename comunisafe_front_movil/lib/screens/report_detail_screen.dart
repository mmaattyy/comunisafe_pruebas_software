import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/severity_config.dart';
import '../config/utils.dart';
import '../models/report.dart';
import '../models/comment.dart';
import '../providers/theme_provider.dart';
import '../providers/app_data_provider.dart';
import '../widgets/app_screen.dart';
import '../widgets/author_badge.dart';
import '../widgets/empty_state.dart';
import '../widgets/image_carousel.dart';
import 'report_location_map_screen.dart';
import 'user_profile_screen.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;

  const ReportDetailScreen({Key? key, required this.reportId}) : super(key: key);

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  bool _isLoadingComments = true;

  @override
  void initState() {
    super.initState();
    _fetchComments();
  }

  Future<void> _fetchComments() async {
    try {
      await Provider.of<AppDataProvider>(context, listen: false)
          .loadCommentsForReport(widget.reportId);
    } catch (e) {
      debugPrint('Error loading comments: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingComments = false;
        });
      }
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
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _showDeleteConfirmation(BuildContext context, AppDataProvider appData, Report report) {
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDark;
    final colors = isDark ? darkColors : lightColors;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Spacing.md),
          ),
          title: Text(
            '¿Eliminar reporte?',
            style: TextStyle(color: colors.text, fontWeight: FontWeight.bold),
          ),
          content: Text(
            '¿Estás seguro de que deseas eliminar permanentemente este reporte? Esta acción no se puede deshacer.',
            style: TextStyle(color: colors.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancelar',
                style: TextStyle(color: colors.textMuted),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext); // Close dialog
                
                // Show loading indicator
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => Center(
                    child: CircularProgressIndicator(color: colors.primary),
                  ),
                );

                final success = await appData.deleteReport(report.id);
                
                if (context.mounted) {
                  Navigator.pop(context); // Close loading indicator
                  if (success) {
                    showCustomSnackBar(
                      context,
                      message: 'Reporte eliminado con éxito',
                      variant: 'success',
                    );
                    Navigator.pop(context); // Go back to feed
                  } else {
                    showCustomSnackBar(
                      context,
                      message: 'Error al eliminar el reporte',
                      variant: 'error',
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.danger,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Spacing.sm),
                ),
              ),
              child: const Text(
                'Eliminar',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final appData = Provider.of<AppDataProvider>(context);

    // Find the report
    Report? report;
    try {
      report = appData.reports.firstWhere((r) => r.id == widget.reportId);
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
              title: 'No encontramos ese reporte',
              description: 'Parece que este contenido ya no está disponible dentro del prototipo.',
              icon: LucideIcons.message_square,
              actionTitle: 'Volver',
              onAction: () => Navigator.pop(context),
            ),
          ),
        ),
      );
    }

    final comments = appData.commentsByReport[report.id] ?? [];
    final severity = severityConfig[report.severity]!;

    // Simulating getAuthorSnapshot helper
    final isMe = report.authorId == appData.profile.id;
    final authorSince = isMe ? appData.profile.since : 'Abr. 2024';
    final authorReportCount = isMe
        ? appData.reports.where((item) => item.authorId == appData.profile.id).length
        : 6; // mock value matching mockup data

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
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
                  Text(
                    'Detalle del reporte',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (isMe) ...[
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _showDeleteConfirmation(context, appData, report!),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.danger.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        alignment: Alignment.center,
                        child: Icon(LucideIcons.trash_2, color: colors.danger, size: 20),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: Spacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ImageCarousel(images: report.images, height: 300, allowExpand: true),
                    const SizedBox(height: Spacing.lg),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AuthorBadge(
                            name: report.authorName,
                            reportCount: authorReportCount,
                            since: authorSince,
                            variant: 'compact',
                            authorId: report.authorId,
                          ),
                          const SizedBox(height: Spacing.lg),
                          Text(
                            report.title,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            report.description,
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 15,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: Spacing.lg),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (report.status == 'resuelto')
                                _buildDetailStatusBadge(report.status, colors, isDark),
                              if (report.severity != 'normal')
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isDark ? severity.softDark : severity.soft,
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(color: severity.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(severity.icon, color: severity.color, size: 13),
                                      const SizedBox(width: 5),
                                      Text(
                                        severity.label,
                                        style: TextStyle(
                                          color: severity.color,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(LucideIcons.clock, color: colors.textMuted, size: 13),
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
                              ),
                            ],
                          ),
                          const SizedBox(height: Spacing.lg),
                          if (report.coordinates != null) ...[
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ReportLocationMapScreen(reportId: widget.reportId),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: 12),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: colors.surfaceMuted,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(LucideIcons.map_pin, color: colors.primary, size: 16),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Ver ubicación en mapa',
                                            style: TextStyle(
                                              color: colors.text,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            report.location,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: colors.textMuted, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceMuted,
                                        borderRadius: BorderRadius.circular(AppRadius.pill),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(LucideIcons.crosshair, color: colors.primary, size: 14),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Abrir',
                                            style: TextStyle(
                                              color: colors.primary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: Spacing.lg),
                          ],
                          if (isMe || appData.profile.role == 'admin') ...[
                            _buildResolutionCard(report, appData, colors),
                            const SizedBox(height: Spacing.lg),
                          ],
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: colors.border),
                                bottom: BorderSide(color: colors.border),
                              ),
                            ),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () async {
                                    await appData.toggleLike(widget.reportId);
                                  },
                                  child: Row(
                                    children: [
                                      Icon(
                                        report.isLiked ? LucideIcons.heart : LucideIcons.heart,
                                        color: report.isLiked ? colors.danger : colors.textMuted,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${report.likes}',
                                        style: TextStyle(color: colors.textMuted, fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: Spacing.xl),
                                Row(
                                  children: [
                                    Icon(LucideIcons.message_circle, color: colors.textMuted, size: 22),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${comments.length}',
                                      style: TextStyle(color: colors.textMuted, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: Spacing.xl),
                                Row(
                                  children: [
                                    Icon(LucideIcons.eye, color: colors.textMuted, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${report.views}',
                                      style: TextStyle(color: colors.textMuted, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: Spacing.lg),
                          Text(
                            'Comentarios (${comments.length})',
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: Spacing.md),
                          if (_isLoadingComments)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: Spacing.xl),
                                child: CircularProgressIndicator(
                                  color: colors.primary,
                                ),
                              ),
                            )
                          else if (comments.isNotEmpty)
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: comments.length,
                              separatorBuilder: (context, index) => const SizedBox(height: Spacing.md),
                              itemBuilder: (context, index) {
                                final comment = comments[index];
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => UserProfileScreen(userId: comment.authorId),
                                          ),
                                        );
                                      },
                                      child: MouseRegion(
                                        cursor: SystemMouseCursors.click,
                                        child: Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: colors.primary,
                                            borderRadius: BorderRadius.circular(18),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            _getInitials(comment.authorName),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: Spacing.sm),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(Spacing.md),
                                        decoration: BoxDecoration(
                                          color: colors.surface,
                                          borderRadius: BorderRadius.circular(AppRadius.md),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => UserProfileScreen(userId: comment.authorId),
                                                  ),
                                                );
                                              },
                                              child: MouseRegion(
                                                cursor: SystemMouseCursors.click,
                                                child: Text(
                                                  comment.authorName,
                                                  style: TextStyle(
                                                    color: colors.text,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              comment.text,
                                              style: TextStyle(
                                                color: colors.textMuted,
                                                fontSize: 14,
                                                height: 1.45,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              formatRelativeTime(comment.createdAt),
                                              style: TextStyle(color: colors.textMuted, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            )
                          else
                            EmptyState(
                              title: 'Sé el primero en comentar',
                              description: 'Aún no hay comentarios en este reporte. Puedes abrir la conversación con un mensaje breve.',
                              icon: LucideIcons.message_circle,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      maxLines: 3,
                      minLines: 1,
                      style: TextStyle(color: colors.text, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Escribe un comentario...',
                        hintStyle: TextStyle(color: colors.textMuted.withOpacity(0.55)),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  ListenableBuilder(
                    listenable: _commentController,
                    builder: (context, child) {
                      final hasText = _commentController.text.trim().isNotEmpty;
                      return GestureDetector(
                        onTap: hasText
                            ? () async {
                                final text = _commentController.text;
                                _commentController.clear();
                                FocusScope.of(context).unfocus();
                                await appData.addComment(widget.reportId, text);
                                if (context.mounted && appData.isAuthenticated) {
                                  showCustomSnackBar(
                                    context,
                                    message: '¡Comentario publicado con éxito!',
                                    variant: 'success',
                                  );
                                }
                              }
                            : null,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: hasText ? colors.primary : colors.border,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(LucideIcons.send, color: Colors.white, size: 18),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailStatusBadge(String status, AppColors colors, bool isDark) {
    if (status != 'resuelto') {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: colors.success.withOpacity(isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: colors.success.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.circle_check, color: colors.success, size: 13),
          const SizedBox(width: 5),
          Text(
            'Resuelto',
            style: TextStyle(
              color: colors.success,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResolutionCard(Report report, AppDataProvider appData, AppColors colors) {
    final bool isResolved = report.status == 'resuelto';
    
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: isResolved 
            ? colors.success.withOpacity(0.08) 
            : colors.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isResolved 
              ? colors.success.withOpacity(0.25) 
              : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isResolved ? LucideIcons.circle_check : LucideIcons.circle_question_mark,
                color: isResolved ? colors.success : colors.primary,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                isResolved ? 'Reporte Resuelto' : '¿Problema solucionado?',
                style: TextStyle(
                  color: isResolved ? colors.success : colors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isResolved 
                ? 'Marcaste este problema como solucionado. Si volvió a ocurrir o aún persiste, puedes volver a abrirlo.'
                : 'Si el problema ya se solucionó (ej: repararon la luminaria, limpiaron los desechos), márcalo como resuelto para informar a los vecinos.',
            style: TextStyle(
              color: colors.textMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isResolved ? colors.surfaceMuted : colors.success,
                foregroundColor: isResolved ? colors.text : Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: isResolved ? BorderSide(color: colors.border) : BorderSide.none,
                ),
              ),
              onPressed: () async {
                final newStatus = isResolved ? 'abierto' : 'resuelto';
                final success = await appData.updateReportStatus(report.id, newStatus);
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isResolved 
                            ? 'Reporte reabierto con éxito' 
                            : '¡Gracias por reportar la solución!'
                      ),
                      backgroundColor: isResolved ? colors.primary : colors.success,
                    ),
                  );
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isResolved ? LucideIcons.rotate_ccw : LucideIcons.check,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isResolved ? 'Reabrir reporte' : 'Marcar como Resuelto',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
