import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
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

class HistoryPenjualanScreen extends ConsumerWidget {
  const HistoryPenjualanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = ref.watch(saleHistoryProvider);
    return GradientScaffold(
      title: 'Riwayat Pembelian',
      body: sales.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorRetry(
          error: e,
          onRetry: () => ref.invalidate(saleHistoryProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              title: 'Belum Ada Riwayat Pembelian',
              message: 'Transaksi pembelian sparepart Anda akan muncul di sini.',
              icon: Icons.receipt_long_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) => _SaleCard(sale: list[i]),
          );
        },
      ),
    );
  }
}

class _SaleCard extends StatelessWidget {
  const _SaleCard({required this.sale});
  final SaleHistory sale;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: () => context.push(Routes.historyPenjualanDetail, extra: sale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(sale.noFaktur,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
              ),
              Text(Formatters.date(sale.tanggal),
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  sale.pelangganNama.isNotEmpty
                      ? sale.pelangganNama
                      : sale.tenantNama,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12.5),
                ),
              ),
              if (sale.statusPembayaran.isNotEmpty)
                StatusChip(
                  label: paymentStatusLabel(sale.statusPembayaran),
                  color: paymentStatusColor(sale.statusPembayaran),
                  dense: true,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${sale.items.length} item',
              style: const TextStyle(fontSize: 12.5)),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Transaksi',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12.5)),
                  if (sale.metodeBayar.isNotEmpty)
                    Text(sale.metodeBayar.toUpperCase(),
                        style: const TextStyle(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5)),
                ],
              ),
              Text(Formatters.rupiah(sale.total),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.primary)),
            ],
          ),
        ],
      ),
    );
  }
}
