import 'package:flutter/material.dart';

import '../network/api_error.dart';
import '../theme/app_colors.dart';
import 'gradient_button.dart';

/// Placeholder error yang ramah untuk cabang `AsyncValue.error`. Menampilkan
/// pesan dari [friendlyApiError] plus tombol "Coba Lagi" — dibutuhkan karena
/// error state bukan widget scrollable sehingga pull-to-refresh tak bisa
/// dipakai di atasnya. [onRetry] biasanya `() => ref.invalidate(provider)`.
class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final timeout = isTimeout(error);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.deepNavy.withValues(alpha: 0.10),
                    AppColors.royalBlue.withValues(alpha: 0.06),
                  ],
                ),
              ),
              child: Icon(
                timeout ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
                size: 56,
                color: AppColors.royalBlue,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              timeout ? 'Koneksi Timeout' : 'Gagal Memuat',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              friendlyApiError(error),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: 180,
                child: GradientButton(
                  label: 'Coba Lagi',
                  icon: Icons.refresh_rounded,
                  height: 48,
                  onPressed: onRetry,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
