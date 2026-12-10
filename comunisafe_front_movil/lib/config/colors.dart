import 'package:flutter/material.dart';

class AppColors {
  final Color background;
  final Color backgroundAccent;
  final Color surface;
  final Color surfaceMuted;
  final Color overlay;
  final Color primary;
  final Color primaryLight;
  final Color mint;
  final Color accent;
  final Color text;
  final Color textMuted;
  final Color border;
  final Color success;
  final Color warning;
  final Color danger;
  final Color white;

  const AppColors({
    required this.background,
    required this.backgroundAccent,
    required this.surface,
    required this.surfaceMuted,
    required this.overlay,
    required this.primary,
    required this.primaryLight,
    required this.mint,
    required this.accent,
    required this.text,
    required this.textMuted,
    required this.border,
    required this.success,
    required this.warning,
    required this.danger,
    required this.white,
  });
}

const lightColors = AppColors(
  background: Color(0xFFF4F7FB),
  backgroundAccent: Color(0xFFE9F1F8),
  surface: Color(0xFFFFFFFF),
  surfaceMuted: Color(0xFFEEF3F7),
  overlay: Color(0xF5F4F7FB), // rgba(244, 247, 251, 0.96)
  primary: Color(0xFF42617D),
  primaryLight: Color(0xFFA7C7E7),
  mint: Color(0xFF87C9B2),
  accent: Color(0xFFF4A28C),
  text: Color(0xFF1E2937),
  textMuted: Color(0xFF627287),
  border: Color(0xFFD8E3ED),
  success: Color(0xFF3AA76D),
  warning: Color(0xFFE58B3C),
  danger: Color(0xFFD95050),
  white: Color(0xFFFFFFFF),
);

const darkColors = AppColors(
  background: Color(0xFF111A23),
  backgroundAccent: Color(0xFF172331),
  surface: Color(0xFF182330),
  surfaceMuted: Color(0xFF223243),
  overlay: Color(0xF2111A23), // rgba(17, 26, 35, 0.95)
  primary: Color(0xFF79A8D8),
  primaryLight: Color(0xFFAFCFEB),
  mint: Color(0xFF88C7B5),
  accent: Color(0xFFF2A98D),
  text: Color(0xFFF1F5F9),
  textMuted: Color(0xFFA6B5C6),
  border: Color(0xFF2B3E52),
  success: Color(0xFF53C287),
  warning: Color(0xFFF0A45C),
  danger: Color(0xFFF27E7E),
  white: Color(0xFFFFFFFF),
);

class Spacing {
  static const double xs = 6.0;
  static const double sm = 10.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
}

class AppRadius {
  static const double sm = 14.0;
  static const double md = 20.0;
  static const double lg = 28.0;
  static const double pill = 999.0;
}

List<BoxShadow> appShadow(Color color, [double opacity = 0.08]) {
  return [
    BoxShadow(
      color: color.withOpacity(opacity),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];
}
