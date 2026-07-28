import 'package:flutter/material.dart';

/// GARASIN brand color palette (from requirement.md).
class AppColors {
  AppColors._();

  // Primary — Biru Telur Asin
  static const Color primary = Color(0xFF3AB7BF);
  static const Color primaryLight = Color(0xFF57D6DD);
  static const Color primaryDark = Color(0xFF2A9098);

  // Deep brand — identitas header (diangkat dari login screen)
  static const Color deepNavy = Color(0xFF1A2A6C);
  static const Color royalBlue = Color(0xFF1565C0);
  static const Color deepTeal = Color(0xFF0097A7);

  // Secondary — Kuning Emas
  static const Color secondary = Color(0xFFFFC107);
  static const Color secondaryLight = Color(0xFFFFD54F);

  // Neutrals
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF1A1A1A);

  // Surfaces / backgrounds
  static const Color background = Color(0xFFF4FAFB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEFF6F7);

  // Text
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  // Lines / dividers
  static const Color border = Color(0xFFE5EAEC);

  // Status / semantic
  static const Color success = Color(0xFF2BB673);
  static const Color warning = Color(0xFFF5A623);
  static const Color danger = Color(0xFFE5484D);
  static const Color info = Color(0xFF3AB7BF);

  // Glassmorphism overlay
  static const Color glassFill = Color(0x33FFFFFF);
  static const Color glassBorder = Color(0x4DFFFFFF);
}
