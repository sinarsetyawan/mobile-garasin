import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/gradients.dart';

/// Reusable GARASIN brand mark (icon + optional wordmark).
class GarasinLogo extends StatelessWidget {
  const GarasinLogo({
    super.key,
    this.size = 72,
    this.showWordmark = true,
    this.onDark = false,
  });

  final double size;
  final bool showWordmark;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: onDark ? null : AppGradients.primary,
            color: onDark ? Colors.white : null,
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Icon(
            Icons.car_repair,
            size: size * 0.52,
            color: onDark ? AppColors.primary : Colors.white,
          ),
        ),
        if (showWordmark) ...[
          SizedBox(height: size * 0.22),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
              children: [
                TextSpan(
                  text: 'GARA',
                  style: TextStyle(
                      color: onDark ? Colors.white : AppColors.primary),
                ),
                TextSpan(
                  text: 'SIN',
                  style: TextStyle(
                      color: onDark ? AppColors.secondary : AppColors.secondary),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
