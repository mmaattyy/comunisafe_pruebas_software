import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/category_config.dart';
import '../config/severity_config.dart';
import '../config/utils.dart';
import '../models/report.dart';
import '../providers/theme_provider.dart';
import 'author_badge.dart';
import 'image_carousel.dart';

class ReportCard extends StatelessWidget {
  final Report report;
  final String authorSince;
  final int authorReportCount;
  final VoidCallback onPress;
  final VoidCallback onLikePress;

  const ReportCard({
    Key? key,
    required this.report,
    required this.authorSince,
    required this.authorReportCount,
    required this.onPress,
    required this.onLikePress,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final category = categoryConfig[report.category] ?? categoryConfig['Otros']!;

    return GestureDetector(
      onTap: onPress,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: appShadow(colors.primary, 0.08),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ImageCarousel(images: report.images),
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? category.softDark : category.soft,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(category.icon, color: category.color, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          report.category,
                          style: TextStyle(
                            color: category.color,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 14,
                  right: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (report.severity != 'normal')
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: report.severity == 'critico'
                                ? const Color(0xFFD95050).withOpacity(0.92)
                                : const Color(0xFFE58B3C).withOpacity(0.92),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.triangle_alert,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                severityConfig[report.severity]!.label.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (report.status == 'resuelto') ...[
                        const SizedBox(height: 6),
                        _buildStatusBadge(report.status, colors),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(Spacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AuthorBadge(
                    name: report.authorName,
                    reportCount: authorReportCount,
                    since: authorSince,
                    authorId: report.authorId,
                  ),
                  const SizedBox(height: Spacing.md),
                  Text(
                    report.title,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    report.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: Spacing.md),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.map_pin, color: colors.textMuted, size: 14),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              report.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: colors.textMuted, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.clock, color: colors.textMuted, size: 14),
                          const SizedBox(width: 5),
                          Text(
                            formatRelativeTime(report.createdAt),
                            style: TextStyle(color: colors.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  const Divider(height: 1, thickness: 1),
                  const SizedBox(height: Spacing.md),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: onLikePress,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              report.isLiked ? LucideIcons.heart : LucideIcons.heart,
                              color: report.isLiked ? colors.danger : colors.textMuted,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${report.likes}',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Spacing.lg),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.message_circle, color: colors.textMuted, size: 19),
                          const SizedBox(width: 8),
                          Text(
                            '${report.comments}',
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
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
  }

  Widget _buildStatusBadge(String status, AppColors colors) {
    if (status != 'resuelto') {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: colors.success.withOpacity(0.92),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.circle_check,
            color: Colors.white,
            size: 13,
          ),
          SizedBox(width: 5),
          Text(
            'RESUELTO',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
