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
import '../../core/widgets/history_search_bar.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class HistoryPenjualanScreen extends ConsumerStatefulWidget {
  const HistoryPenjualanScreen({super.key});

  @override
  ConsumerState<HistoryPenjualanScreen> createState() =>
      _HistoryPenjualanScreenState();
}

class _HistoryPenjualanScreenState
    extends ConsumerState<HistoryPenjualanScreen> {
  String _query = '';
  DateTimeRange? _range;

  HistoryFilter get _filterParams =>
      (q: _query, start: _range?.start, end: _range?.end);

  Future<void> _onRefresh() async {
    ref.invalidate(saleHistoryProvider(_filterParams));
    await ref.read(saleHistoryProvider(_filterParams).future);
  }

  @override
  Widget build(BuildContext context) {
    final sales = ref.watch(saleHistoryProvider(_filterParams));
    return GradientScaffold(
      title: 'Riwayat Pembelian',
      body: Column(
        children: [
          HistorySearchBar(
            hintText: 'Cari no faktur...',
            onQueryChanged: (q) => setState(() => _query = q),
            range: _range,
            onRangeChanged: (r) => setState(() => _range = r),
          ),
          Expanded(
            child: sales.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorRetry(
                error: e,
                onRetry: () => ref.invalidate(saleHistoryProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _onRefresh,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: [
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight),
                              child: const EmptyState(
                                title: 'Belum Ada Riwayat Pembelian',
                                message:
                                    'Transaksi pembelian sparepart Anda akan muncul di sini.',
                                icon: Icons.receipt_long_outlined,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => _SaleCard(sale: list[i]),
                  ),
                );
              },
            ),
          ),
        ],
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
          Text(
            sale.pelangganNama.isNotEmpty
                ? sale.pelangganNama
                : sale.tenantNama,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12.5),
          ),
          if (sale.statusPembayaran.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                StatusChip(
                  label: paymentStatusLabel(sale.statusPembayaran),
                  color: paymentStatusColor(sale.statusPembayaran),
                  dense: true,
                ),
              ],
            ),
          ],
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
