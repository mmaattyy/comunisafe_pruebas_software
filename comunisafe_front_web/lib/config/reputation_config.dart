import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class ReputationLevel {
  final String key;
  final String label;
  final String shortLabel;
  final int minReports;
  final int? nextLevel;
  final IconData icon;
  final Color color;
  final Color soft;
  final Color softDark;
  final Color border;
  final List<Color> gradient;
  final String trustMessage;

  const ReputationLevel({
    required this.key,
    required this.label,
    required this.shortLabel,
    required this.minReports,
    this.nextLevel,
    required this.icon,
    required this.color,
    required this.soft,
    required this.softDark,
    required this.border,
    required this.gradient,
    required this.trustMessage,
  });
}

const List<ReputationLevel> reputationLevels = [
  ReputationLevel(
    key: 'guardian',
    label: 'Guardián Comunitario',
    shortLabel: 'Guardián',
    minReports: 26,
    nextLevel: null,
    icon: LucideIcons.trophy,
    color: Color(0xFFD19A2C),
    soft: Color(0xFFFFF6D9),
    softDark: Color(0xFF40331C),
    border: Color(0xFFEFD487),
    gradient: [Color(0xFFF2BB4B), Color(0xFFD19A2C)],
    trustMessage:
        'Tiene trayectoria comprobada en la plataforma y genera reportes valiosos para su barrio.',
  ),
  ReputationLevel(
    key: 'committed',
    label: 'Vecino Comprometido',
    shortLabel: 'Comprometido',
    minReports: 11,
    nextLevel: 26,
    icon: LucideIcons.flame,
    color: Color(0xFFEC8B4C),
    soft: Color(0xFFFFE8DB),
    softDark: Color(0xFF41281D),
    border: Color(0xFFF3C195),
    gradient: [Color(0xFFF5A96B), Color(0xFFEC8B4C)],
    trustMessage:
        'Participa de forma constante y ayuda a visibilizar problemas importantes de la comunidad.',
  ),
  ReputationLevel(
    key: 'active',
    label: 'Vecino Activo',
    shortLabel: 'Activo',
    minReports: 4,
    nextLevel: 11,
    icon: LucideIcons.star,
    color: Color(0xFF4E8FDA),
    soft: Color(0xFFE4F0FE),
    softDark: Color(0xFF203245),
    border: Color(0xFFACCAF1),
    gradient: [Color(0xFF83B3EE), Color(0xFF4E8FDA)],
    trustMessage:
        'Contribuye con reportes útiles y confiables para mantener a los vecinos informados.',
  ),
  ReputationLevel(
    key: 'new',
    label: 'Vecino Nuevo',
    shortLabel: 'Nuevo',
    minReports: 0,
    nextLevel: 4,
    icon: LucideIcons.leaf,
    color: Color(0xFF4AAE77),
    soft: Color(0xFFE5F7EE),
    softDark: Color(0xFF1E352A),
    border: Color(0xFF9FDEBA),
    gradient: [Color(0xFF73D09B), Color(0xFF4AAE77)],
    trustMessage:
        'Acaba de comenzar su participación en ComuniSafe y ya está aportando a la comunidad.',
  ),
];

ReputationLevel getReputation(int reportCount) {
  return reputationLevels.firstWhere(
    (level) => reportCount >= level.minReports,
    orElse: () => reputationLevels.last,
  );
}
