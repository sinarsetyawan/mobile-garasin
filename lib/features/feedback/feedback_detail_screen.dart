import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';

/// Tampilan hasil feedback (read-only): rating tiap aspek, komentar pelanggan,
/// status, dan tanggapan (balasan) dari cabang. Tarik-refresh untuk mengecek
/// balasan terbaru.
class FeedbackDetailScreen extends ConsumerWidget {
  const FeedbackDetailScreen({super.key, required this.transaksiId});

  final String transaksiId;

  static const _statusLabel = {
    'OPEN': 'Menunggu ditinjau',
    'RESOLVED': 'Sudah ditanggapi',
    'CLOSED': 'Ditutup',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(feedbackDetailProvider(transaksiId));
    return GradientScaffold(
      title: 'Hasil Feedback',
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(feedbackDetailProvider(transaksiId)),
        ),
        data: (result) {
          if (result == null) {
            return const _ErrorState(message: 'Belum ada feedback untuk transaksi ini.');
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(feedbackDetailProvider(transaksiId));
              await ref.read(feedbackDetailProvider(transaksiId).future);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Penilaian Anda',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    StatusChip(
                      label: _statusLabel[result.status] ?? result.status,
                      color: statusColor(
                          result.status == 'OPEN' ? 'menunggu' : 'selesai'),
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(
                    children: [
                      for (final r in result.ratings) ...[
                        _RatingDisplayRow(
                          label: feedbackKategori[r.kategori] ?? r.kategori,
                          value: r.rating,
                        ),
                        if (r != result.ratings.last) const Divider(height: 20),
                      ],
                    ],
                  ),
                ),
                if (result.komentar != null) ...[
                  const SizedBox(height: 16),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Komentar Anda',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 6),
                        Text(result.komentar!,
                            style: const TextStyle(
                                fontSize: 13.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _CabangReply(balasan: result.balasan),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Kartu tanggapan cabang; menampilkan balasan atau placeholder.
class _CabangReply extends StatelessWidget {
  const _CabangReply({required this.balasan});

  final String? balasan;

  @override
  Widget build(BuildContext context) {
    final hasReply = balasan != null && balasan!.isNotEmpty;
    return GlassCard(
      color: hasReply
          ? AppColors.primary.withValues(alpha: 0.06)
          : AppColors.surfaceMuted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.store_mall_directory_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              const Text('Tanggapan Cabang',
                  style:
                      TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasReply ? balasan! : 'Cabang belum memberi tanggapan.',
            style: TextStyle(
              fontSize: 13.5,
              color: hasReply ? AppColors.textPrimary : AppColors.textMuted,
              fontStyle: hasReply ? FontStyle.normal : FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu baris aspek + bintang read-only.
class _RatingDisplayRow extends StatelessWidget {
  const _RatingDisplayRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(label,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        ),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                i <= value ? Icons.star_rounded : Icons.star_border_rounded,
                color: i <= value ? AppColors.secondary : AppColors.textMuted,
                size: 24,
              ),
          ],
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.rate_review_outlined,
                size: 48, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary)),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
            ],
          ],
        ),
      ),
    );
  }
}
