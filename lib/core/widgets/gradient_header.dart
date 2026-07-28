import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/gradients.dart';

/// Ikon status bar (jam, sinyal, baterai) versi terang — wajib dipakai di atas
/// header navy, kalau tidak ikonnya tetap gelap dan nyaris tak terlihat.
const kLightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light, // Android
  statusBarBrightness: Brightness.dark, // iOS
);

/// Header bergradient deep-navy — identitas visual yang sama dengan login.
///
/// Menggantikan `AppBar` polos di seluruh layar pasca-login. Lingkaran glow
/// dekoratifnya diangkat dari login screen supaya kedua sisi aplikasi
/// benar-benar memakai bahasa visual yang sama.
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBack = true,
    this.leading,
    this.child,
    this.bottomRadius = 0,
  });

  /// Judul besar, putih tebal.
  final String title;

  /// Baris kecil di atas judul, mis. "Bengkel Jaya Motor · Cabang Kemang".
  final String? subtitle;

  /// Aksi di kanan atas. Bungkus ikon dengan [HeaderIconButton] agar senada.
  final List<Widget>? actions;

  /// Tombol kembali otomatis muncul bila route bisa di-pop.
  final bool showBack;

  /// Mengganti tombol kembali dengan widget lain (mis. avatar).
  final Widget? leading;

  /// Konten tambahan di area gradient — hero card, switcher tenant, tab bar.
  final Widget? child;

  /// Radius sudut bawah. Dipakai saat header berdiri sendiri tanpa sheet.
  final double bottomRadius;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final showBackButton = showBack && leading == null && canPop;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kLightStatusBar,
      child: ClipRRect(
        borderRadius:
            BorderRadius.vertical(bottom: Radius.circular(bottomRadius)),
        child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppGradients.header),
        child: Stack(
          children: [
            // ── Lingkaran glow dekoratif (sama seperti login) ──────────────
            Positioned(
              top: -90,
              right: -70,
              child: _GlowCircle(
                size: 240,
                color: AppColors.primaryLight.withValues(alpha: 0.22),
              ),
            ),
            Positioned(
              bottom: -110,
              left: -80,
              child: _GlowCircle(
                size: 250,
                color: AppColors.secondary.withValues(alpha: 0.14),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 12),
                        ] else if (showBackButton) ...[
                          HeaderIconButton(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Kembali',
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (subtitle != null)
                                Text(
                                  subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.75),
                                    fontSize: 12.5,
                                  ),
                                ),
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (actions != null) ...[
                          const SizedBox(width: 8),
                          ...actions!,
                        ],
                      ],
                    ),
                    if (child != null) ...[
                      const SizedBox(height: 18),
                      child!,
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

/// Tombol ikon bulat semi-transparan untuk dipakai di atas [GradientHeader].
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.badgeCount = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  /// Bila > 0, tampilkan lencana merah kecil (mis. notifikasi belum dibaca).
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    Widget button = InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );

    if (badgeCount > 0) {
      button = Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              constraints: const BoxConstraints(minWidth: 18),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.deepNavy, width: 1.5),
              ),
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      );
    }

    button = Material(color: Colors.transparent, child: button);
    return tooltip == null
        ? button
        : Tooltip(message: tooltip!, child: button);
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size, required this.color});
  final double size;
  final Color color;

  /// Memudar ke transparan, bukan lingkaran solid — tepi yang tegas terbaca
  /// sebagai bercak, bukan cahaya.
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0.35, 1.0],
          ),
        ),
      );
}
