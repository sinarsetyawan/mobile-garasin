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
