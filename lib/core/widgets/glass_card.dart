import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Soft, rounded card with optional light glassmorphism blur.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.glass = false,
    this.color,
    this.borderRadius = 22,
    this.border,
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool glass;
  final Color? color;
  final double borderRadius;
  final BoxBorder? border;

  /// Bayangan lebih dalam untuk kartu hero — setara kartu form di login.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? (glass ? AppColors.glassFill : AppColors.surface),
        borderRadius: radius,
        border: border ??
            (glass ? Border.all(color: AppColors.glassBorder) : null),
        boxShadow: glass
            ? null
            : [
                BoxShadow(
                  color: AppColors.black
                      .withValues(alpha: elevated ? 0.14 : 0.07),
                  blurRadius: elevated ? 32 : 24,
                  offset: Offset(0, elevated ? 12 : 10),
                ),
              ],
      ),
      child: child,
    );

    Widget card = glass
        ? ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: content,
            ),
          )
        : content;

    if (onTap != null) {
      card = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: card,
        ),
      );
    }
    return card;
  }
}
