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
    return Image.asset(
      'assets/images/logo.png',
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}
