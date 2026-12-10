import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class SeverityStyle {
  final String label;
  final IconData icon;
  final Color color;
  final Color soft;
  final Color softDark;
  final Color border;
  final List<Color> gradient;

  const SeverityStyle({
    required this.label,
    required this.icon,
    required this.color,
    required this.soft,
    required this.softDark,
    required this.border,
    required this.gradient,
  });
}

const Map<String, SeverityStyle> severityConfig = {
  'normal': SeverityStyle(
    label: 'Normal',
    icon: LucideIcons.circle_check_big,
    color: Color(0xFF33A36B),
    soft: Color(0xFFE7F8EE),
    softDark: Color(0xFF173126),
    border: Color(0xFFA9E6C2),
    gradient: [Color(0xFF5DCB8C), Color(0xFF33A36B)],
  ),
  'urgente': SeverityStyle(
    label: 'Urgente',
    icon: LucideIcons.triangle_alert,
    color: Color(0xFFE58B3C),
    soft: Color(0xFFFFF1E2),
    softDark: Color(0xFF38271C),
    border: Color(0xFFF3C38C),
    gradient: [Color(0xFFF5A860), Color(0xFFE58B3C)],
  ),
  'critico': SeverityStyle(
    label: 'Crítico',
    icon: LucideIcons.siren,
    color: Color(0xFFD95050),
    soft: Color(0xFFFDE8E8),
    softDark: Color(0xFF3E2326),
    border: Color(0xFFF0AAAA),
    gradient: [Color(0xFFEE7676), Color(0xFFD95050)],
  ),
};
