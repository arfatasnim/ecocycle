import 'package:flutter/material.dart';

/// AppColors defines the eco-friendly color palette for the EcoCycle application.
/// - Primary: Forest Green (#245C46)
/// - Secondary: Sage Green (#A8C7A1)
/// - Background: Warm Off-White (#F7F8F2)
/// - Accent: Soft Yellow (#F2D675)
class AppColors {
  // Brand Colors
  static const Color primary = Color(0xFF245C46); // Forest green
  static const Color primaryDark = Color(0xFF194232);
  static const Color primaryLight = Color(0xFF3B7B61);
  static const Color primaryContainer = Color(0xFFE4EDE7);

  static const Color secondary = Color(0xFFA8C7A1); // Sage green
  static const Color secondaryLight = Color(0xFFEDF5EC);
  static const Color secondaryDark = Color(0xFF789D70);

  static const Color background = Color(0xFFF7F8F2); // Warm off-white
  static const Color surface = Color(0xFFFFFFFF); // Card surface white
  static const Color surfaceVariant = Color(0xFFF0F2EB);

  static const Color accent = Color(0xFFF2D675); // Soft yellow
  static const Color accentLight = Color(0xFFFCF7E5);
  static const Color accentDark = Color(0xFFD4B753);

  // Text Colors
  static const Color textPrimary = Color(0xFF1B382B); // Deep forest slate
  static const Color textSecondary = Color(0xFF5E6D64); // Muted slate green
  static const Color textMuted = Color(0xFF8F9E95); // Subtle caption grey/green
  static const Color textOnPrimary = Colors.white;

  // Status & Badge Colors
  static const Color available = Color(0xFF2E7D32); // Green
  static const Color requested = Color(0xFFE65100); // Amber/Orange
  static const Color sold = Color(0xFF546E7A); // Slate Grey
  static const Color donated = Color(0xFF1976D2); // Friendly Blue

  // UI Element Colors
  static const Color border = Color(0xFFE2E7E1);
  static const Color divider = Color(0xFFEAEFE9);
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);
  static const Color chipBackground = Color(0xFFEDF2EC);

  // Shadows
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF1B382B).withAlpha(15),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF1B382B).withAlpha(10),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
}
