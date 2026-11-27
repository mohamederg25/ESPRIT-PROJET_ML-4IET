import 'package:flutter/material.dart';

class AppColors {
  // Palette du groupe tirée du design Stitch (Calm Academic Flow)
  static const Color primary = Color(0xFF08979D); // Émeraude/Bleu canard principal
  static const Color secondary = Color(0xFF6EC6CA); // Turquoise doux (TP)
  static const Color accent = Color(0xFF8474A1); // Violet/Lavande (Examen)
  static const Color muted = Color(0xFFCCABD8); // Lilas (Autre)
  static const Color darkTeal = Color(0xFF055B5C); // Bleu pétrole profond

  // Fonds et surfaces (Thème sombre moderne)
  static const Color background = Color(0xFF0F1923);
  static const Color surface = Color(0xFF172030);
  static const Color card = Color(0xFF1E2D40);
  static const Color textPrimary = Color(0xFFEFF3F8);
  static const Color textSecondary = Color(0xFF8BA3BE);
  static const Color warning = Color(0xFFFFB020);
  static const Color danger = Color(0xFFFF5252);
  static const Color success = Color(0xFF4CAF50);

  // Couleurs par défaut des types d'événements selon le PDF
  static Color getColorForType(String type) {
    switch (type.toUpperCase()) {
      case 'COURS':
        return primary; // #08979D
      case 'TP':
        return secondary; // #6EC6CA
      case 'EXAMEN':
        return accent; // #8474A1
      case 'AUTRE':
        return muted; // #CCABD8
      default:
        return primary;
    }
  }

  static String getHexForType(String type) {
    switch (type.toUpperCase()) {
      case 'COURS':
        return '#08979D';
      case 'TP':
        return '#6EC6CA';
      case 'EXAMEN':
        return '#8474A1';
      case 'AUTRE':
        return '#CCABD8';
      default:
        return '#08979D';
    }
  }
}
