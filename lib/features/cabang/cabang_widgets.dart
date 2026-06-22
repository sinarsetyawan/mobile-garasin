import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/contact_launcher.dart';

/// Baris info dengan ikon di kiri (alamat/telepon, dll). Dipakai di daftar &
/// detail cabang.
class CabangInfoRow extends StatelessWidget {
  const CabangInfoRow({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13, height: 1.35)),
        ),
      ],
    );
  }
}

/// Tombol kontak WhatsApp + Telepon untuk sebuah cabang. Hanya ditampilkan bila
/// [telepon] tersedia (caller yang menentukan).
class CabangContactButtons extends StatelessWidget {
  const CabangContactButtons({super.key, required this.telepon});
  final String telepon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ContactButton(
            icon: Icons.chat,
            label: 'WhatsApp',
            color: AppColors.success,
            onTap: () => ContactLauncher.openWhatsApp(telepon),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ContactButton(
            icon: Icons.call,
            label: 'Telepon',
            color: AppColors.primary,
            onTap: () => ContactLauncher.openDial(telepon),
          ),
        ),
      ],
    );
  }
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5)),
            ],
          ),
        ),
      ),
    );
  }
}
