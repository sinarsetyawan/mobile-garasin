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

class HistoryServiceScreen extends ConsumerStatefulWidget {
  const HistoryServiceScreen({super.key});

  @override
  ConsumerState<HistoryServiceScreen> createState() =>
      _HistoryServiceScreenState();
}

class _HistoryServiceScreenState extends ConsumerState<HistoryServiceScreen> {
  String _filter = 'Semua';
  String _query = '';
  DateTimeRange? _range;
  static const _filters = ['Semua', 'Selesai', 'Dibatalkan'];

  HistoryFilter get _filterParams =>
      (q: _query, start: _range?.start, end: _range?.end);

  Future<void> _onRefresh() async {
    ref.invalidate(serviceHistoryProvider(_filterParams));
    await ref.read(serviceHistoryProvider(_filterParams).future);
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(serviceHistoryProvider(_filterParams));
    return GradientScaffold(
      title: 'Riwayat Service',
      body: Column(
        children: [
          HistorySearchBar(
            hintText: 'Cari kode transaksi...',
            onQueryChanged: (q) => setState(() => _query = q),
            range: _range,
            onRangeChanged: (r) => setState(() => _range = r),
          ),
          _FilterBar(
            filters: _filters,
            selected: _filter,
            onSelect: (f) => setState(() => _filter = f),
          ),
          Expanded(
            child: history.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorRetry(
                error: e,
                onRetry: () => ref.invalidate(serviceHistoryProvider),
              ),
              data: (list) {
                final filtered = _filter == 'Semua'
                    ? list
                    : list
                        .where((h) => h.status.label == _filter)
                        .toList();
                if (filtered.isEmpty) {
                  final filteredByStatus =
                      list.isNotEmpty && _filter != 'Semua';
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
                              child: EmptyState(
                                title: filteredByStatus
                                    ? 'Tidak Ada Riwayat'
                                    : 'Belum Ada Riwayat Service',
                                message: filteredByStatus
                                    ? 'Tidak ada riwayat untuk filter ini.'
                                    : 'Riwayat servis kendaraan Anda akan muncul di sini.',
                                icon: Icons.history,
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
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) =>
                        _ServiceCard(history: filtered[i]),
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

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filters,
    required this.selected,
    required this.onSelect,
  });
  final List<String> filters;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        children: [
          for (final f in filters)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(f),
                selected: selected == f,
                onSelected: (_) => onSelect(f),
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color:
                      selected == f ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                showCheckmark: false,
              ),
            ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.history});
  final ServiceHistory history;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: () => context.push(Routes.historyServiceDetail, extra: history),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(history.kodeTransaksi,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
              ),
              StatusChip(
                label: history.status.label,
                color: statusColor(history.status.label),
                dense: true,
              ),
              if (history.statusPembayaran.isNotEmpty) ...[
                const SizedBox(width: 6),
                StatusChip(
                  label: paymentStatusLabel(history.statusPembayaran),
                  color: paymentStatusColor(history.statusPembayaran),
                  dense: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          _row(Icons.calendar_today, Formatters.dateTime(history.tanggal)),
          const SizedBox(height: 6),
          _row(Icons.store_mall_directory, history.tenantNama),
          if (history.namaCabang.isNotEmpty) ...[
            const SizedBox(height: 6),
            _row(Icons.location_on_outlined, history.namaCabang),
          ],
          const SizedBox(height: 6),
          _row(Icons.directions_car_filled,
              '${history.vehicle.label} • ${history.vehicle.platNomor}'),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Biaya',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 12.5)),
              Text(
                Formatters.rupiah(history.total),
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 15, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 13)),
          ),
        ],
      );
}
