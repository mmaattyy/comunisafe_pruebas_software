import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../config/reputation_config.dart';
import '../providers/theme_provider.dart';
import '../screens/user_profile_screen.dart';

class AuthorBadge extends StatelessWidget {
  final String name;
  final int reportCount;
  final String since;
  final String? time;
  final String variant; // 'compact' | 'card'
  final String? authorId;

  const AuthorBadge({
    Key? key,
    required this.name,
    required this.reportCount,
    required this.since,
    this.time,
    this.variant = 'compact',
    this.authorId,
  }) : super(key: key);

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
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;
    final level = getReputation(reportCount);

    Widget content;

    if (variant == 'compact') {
      content = Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: level.gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              _getInitials(name),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? level.softDark : level.soft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: level.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(level.icon, color: level.color, size: 11),
                      const SizedBox(width: 4),
                      Text(
                        level.shortLabel,
                        style: TextStyle(
                          color: level.color,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                if (time != null) ...[
                  const Spacer(),
                  Text(
                    time!,
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    } else {
      content = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: level.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(Spacing.md),
              color: isDark ? level.softDark : level.soft,
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: level.gradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _getInitials(name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            color: colors.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.white,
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
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: level.color.withOpacity(0.095),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '$reportCount',
                          style: TextStyle(
                            color: level.color,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'reportes',
                          style: TextStyle(
                            color: level.color,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(Spacing.md),
              color: colors.surface,
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(LucideIcons.shield_check, color: level.color, size: 16),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          level.trustMessage,
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  Row(
                    children: [
                      Icon(LucideIcons.file_text, color: colors.textMuted, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        '$reportCount publicaciones',
                        style: TextStyle(color: colors.textMuted, fontSize: 12),
                      ),
                      const SizedBox(width: 18),
                      Icon(LucideIcons.calendar_days, color: colors.textMuted, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        'Desde $since',
                        style: TextStyle(color: colors.textMuted, fontSize: 12),
                      ),
                      if (time != null) ...[
                        const Spacer(),
                        Text(
                          time!,
                          style: TextStyle(color: colors.textMuted, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (authorId != null) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => UserProfileScreen(userId: authorId!),
            ),
          );
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: content,
        ),
      );
    }

    return content;
  }
}
