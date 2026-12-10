import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class CategoryStyle {
  final IconData icon;
  final Color color;
  final Color soft;
  final Color softDark;

  const CategoryStyle({
    required this.icon,
    required this.color,
    required this.soft,
    required this.softDark,
  });
}

const Map<String, CategoryStyle> categoryConfig = {
  'Basura': CategoryStyle(
    icon: LucideIcons.trash_2,
    color: Color(0xFFE46D62),
    soft: Color(0xFFFDE9E4),
    softDark: Color(0xFF3B2624),
  ),
  'Luminarias': CategoryStyle(
    icon: LucideIcons.lightbulb,
    color: Color(0xFFE7A53A),
    soft: Color(0xFFFFF3D8),
    softDark: Color(0xFF3B321D),
  ),
  'Calles': CategoryStyle(
    icon: LucideIcons.construction,
    color: Color(0xFF5092D9),
    soft: Color(0xFFE2F0FF),
    softDark: Color(0xFF1F3040),
  ),
  'Animales': CategoryStyle(
    icon: LucideIcons.paw_print,
    color: Color(0xFF9B7ADB),
    soft: Color(0xFFEEE6FF),
    softDark: Color(0xFF2F2744),
  ),
  'Seguridad': CategoryStyle(
    icon: LucideIcons.shield_alert,
    color: Color(0xFFEC8B4C),
    soft: Color(0xFFFFE9DC),
    softDark: Color(0xFF40291E),
  ),
  'Otros': CategoryStyle(
    icon: LucideIcons.circle_question_mark,
    color: Color(0xFF73849A),
    soft: Color(0xFFECF1F6),
    softDark: Color(0xFF26303A),
  ),
};
