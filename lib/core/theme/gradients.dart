import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Brand gradients from requirement.md.
class AppGradients {
  AppGradients._();

  /// Gradient 1 — primary action gradient (#3AB7BF → #57D6DD).
  static const LinearGradient primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.primaryLight],
  );

  /// Gradient 2 — accent gradient (#FFC107 → #FFD54F).
  static const LinearGradient secondary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.secondary, AppColors.secondaryLight],
  );

  /// Gradient identitas (#1A2A6C → #1565C0 → #0097A7) — dipakai login,
  /// register, dan latar penuh. Sumber tunggal nuansa "deep" aplikasi.
  static const LinearGradient deep = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.deepNavy, AppColors.royalBlue, AppColors.deepTeal],
    stops: [0.0, 0.5, 1.0],
  );

  /// Varian vertikal untuk header layar — lebih tenang di area sempit.
  static const LinearGradient header = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.deepNavy, AppColors.royalBlue],
  );

  /// Hero gradient (#3AB7BF → #57D6DD → #FFFFFF).
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.primary, AppColors.primaryLight, AppColors.white],
    stops: [0.0, 0.45, 1.0],
  );

  /// Splash background — deeper, glowing variant.
  static const LinearGradient splash = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight],
  );
}
