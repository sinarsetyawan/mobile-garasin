import 'package:flutter/material.dart';

/// GARASIN brand logo using the official image asset.
///
/// [size] controls the height of the image; width scales proportionally.
/// [onDark] adds a subtle white glow shadow for use on dark/gradient backgrounds.
class GarasinLogo extends StatelessWidget {
  const GarasinLogo({
    super.key,
    this.size = 72,
    this.showWordmark = true, // kept for API compatibility — wordmark is part of the image
    this.onDark = false,
  });

  final double size;
  final bool showWordmark;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/images/logo.png',
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
    if (!onDark) return image;
    // Halo putih lembut agar logo tidak "menempel" di header navy.
    return Container(
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.22),
            blurRadius: size * 0.45,
            spreadRadius: size * 0.02,
          ),
        ],
      ),
      child: image,
    );
  }
}
