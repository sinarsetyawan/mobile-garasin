import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Small pill chip used for statuses (booking, payment, reminder, etc.).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.dense = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 12,
        vertical: dense ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 12 : 14, color: color),
            const SizedBox(width: 4),
          ] else ...[
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: dense ? 11 : 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Maps a semantic status name to a brand color.
Color statusColor(String key) {
  switch (key.toLowerCase()) {
    case 'selesai':
    case 'dikonfirmasi':
    case 'lunas':
    case 'aman':
      return AppColors.success;
    case 'diproses':
    case 'pengerjaan':
    case 'pemeriksaan':
    case 'segera service':
    case 'belum lunas':
      return AppColors.warning;
    case 'dibatalkan':
    case 'terlambat service':
    case 'terlambat':
      return AppColors.danger;
    case 'menunggu':
    default:
      return AppColors.primary;
  }
}
