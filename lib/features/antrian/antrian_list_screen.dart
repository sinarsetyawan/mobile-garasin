import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

/// Riwayat antrian (status terminal) — maksimal 7 data terbaru, tanpa paging.
class AntrianHistoryScreen extends ConsumerWidget {
  const AntrianHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(antrianHistoryProvider);
    return GradientScaffold(
      title: 'Riwayat Antrian',
      body: history.when(
        loading: () => const SkeletonList(itemCount: 5, itemHeight: 110),
        error: (e, _) => ErrorRetry(
          error: e,
          onRetry: () => ref.invalidate(antrianHistoryProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              title: 'Belum Ada Riwayat Antrian',
              message:
                  'Antrian yang sudah selesai, dilewati, atau dibatalkan akan tampil di sini.',
              icon: Icons.history,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(antrianHistoryProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) => _AntrianHistoryCard(antrian: items[i]),
            ),
          );
        },
      ),
    );
  }
}

class _AntrianHistoryCard extends StatelessWidget {
  const _AntrianHistoryCard({required this.antrian});
  final Antrian antrian;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      antrian.nomorAntrian,
                      maxLines: 1,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      antrian.tenantNama,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    if (antrian.tanggal != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.schedule,
                              size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            Formatters.date(antrian.tanggal!),
                            style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              StatusChip(
                label: antrian.status.label,
                color: _statusColor(antrian.status),
                dense: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _statusColor(AntrianStatus status) => switch (status) {
        AntrianStatus.done => AppColors.success,
        AntrianStatus.skipped => AppColors.warning,
        AntrianStatus.cancel => AppColors.danger,
        _ => AppColors.primary,
      };
}
