import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../models/report.dart';
import '../providers/theme_provider.dart';
import 'colors.dart';

String formatRelativeTime(String dateStr) {
  try {
    final date = DateTime.parse(dateStr);
    final diff = DateTime.now().difference(date);

    if (diff.inSeconds < 60) {
      return "Ahora mismo";
    }

    if (diff.inMinutes < 60) {
      final minutes = diff.inMinutes;
      return "Hace $minutes min";
    }

    if (diff.inHours < 24) {
      final hours = diff.inHours;
      return "Hace $hours hora${hours == 1 ? "" : "s"}";
    }

    final days = diff.inDays;
    if (days < 7) {
      return "Hace $days día${days == 1 ? "" : "s"}";
    }

    final weeks = (days / 7).round();
    return "Hace $weeks semana${weeks == 1 ? "" : "s"}";
  } catch (_) {
    return "Hace algún tiempo";
  }
}

String formatCompactCount(int value) {
  if (value >= 1000) {
    return "${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1)}k";
  }
  return "$value";
}

double calculateDistanceKm(Coordinates origin, Coordinates destination) {
  final dLat = (destination.lat - origin.lat) * 111;
  final dLng = (destination.lng - origin.lng) * 85;

  return (sqrt(dLat * dLat + dLng * dLng) * 10).round() / 10;
}

void showCustomSnackBar(
  BuildContext context, {
  required String message,
  required String variant, // 'success' | 'error' | 'warning' | 'info'
}) {
  final isDark = Provider.of<ThemeProvider>(context, listen: false).isDark;
  final colors = isDark ? darkColors : lightColors;

  Color accentCol;
  Color borderCol;
  IconData icon;

  if (variant == 'success') {
    accentCol = colors.success;
    borderCol = colors.success.withOpacity(0.35);
    icon = LucideIcons.circle_check_big;
  } else if (variant == 'error') {
    accentCol = colors.danger;
    borderCol = colors.danger.withOpacity(0.35);
    icon = LucideIcons.circle_alert;
  } else if (variant == 'warning') {
    accentCol = colors.warning;
    borderCol = colors.warning.withOpacity(0.35);
    icon = LucideIcons.triangle_alert;
  } else {
    accentCol = colors.primary;
    borderCol = colors.primary.withOpacity(0.35);
    icon = LucideIcons.info;
  }

  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      duration: const Duration(seconds: 3),
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? colors.surface : colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderCol, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : colors.primary).withOpacity(0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: accentCol.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: accentCol, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

