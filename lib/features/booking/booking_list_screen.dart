import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class BookingListScreen extends StatelessWidget {
  const BookingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Booking Saya'),
          toolbarHeight: 64,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Aktif'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push(Routes.bookingCreate),
          backgroundColor: AppColors.primary,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Booking Baru',
              style: TextStyle(color: Colors.white)),
        ),
        body: const TabBarView(
          children: [
            _BookingTab(
              group: BookingGroup.aktif,
              emptyTitle: 'Belum Ada Booking Aktif',
              emptyMessage: 'Buat booking servis pertama Anda sekarang.',
            ),
            _BookingTab(
              group: BookingGroup.riwayat,
              emptyTitle: 'Belum Ada Riwayat',
              emptyMessage:
                  'Booking yang sudah selesai atau dibatalkan akan tampil di sini.',
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingTab extends ConsumerStatefulWidget {
  const _BookingTab({
    required this.group,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final BookingGroup group;
  final String emptyTitle;
  final String emptyMessage;

  @override
  ConsumerState<_BookingTab> createState() => _BookingTabState();
}

class _BookingTabState extends ConsumerState<_BookingTab>
    with AutomaticKeepAliveClientMixin {
  final _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      ref.read(bookingListProvider(widget.group).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = ref.watch(bookingListProvider(widget.group));
    return state.when(
      loading: () => const SkeletonList(),
      error: (e, _) => Center(child: Text('$e')),
      data: (data) {
        if (data.items.isEmpty) {
          return EmptyState(
            title: widget.emptyTitle,
            message: widget.emptyMessage,
            icon: Icons.event_busy,
          );
        }
        return RefreshIndicator(
          onRefresh: () =>
              ref.read(bookingListProvider(widget.group).notifier).refresh(),
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: data.items.length + (data.hasMore ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) {
              if (i >= data.items.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                      child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2))),
                );
              }
              return _BookingCard(booking: data.items[i]);
            },
          ),
        );
      },
    );
  }
}

class _BookingCard extends ConsumerWidget {
  const _BookingCard({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canCancel = booking.status == BookingStatus.menunggu ||
        booking.status == BookingStatus.dikonfirmasi;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (booking.namaPerusahaan != null) ...[
            Text(booking.namaPerusahaan!,
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.bengkelNama,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              StatusChip(
                label: booking.status.label,
                color: statusColor(booking.status.label),
              ),
            ],
          ),
          if (booking.bengkelAlamat != null) ...[
            const SizedBox(height: 4),
            Text(booking.bengkelAlamat!,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12.5)),
          ],
          const Divider(height: 22),
          if (booking.kodeCabang != null) ...[
            _row(Icons.store_mall_directory_outlined,
                'Kode Cabang: ${booking.kodeCabang}'),
            const SizedBox(height: 8),
          ],
          _row(Icons.schedule, 'Booking: ${Formatters.date(booking.tanggal)}'),
          const SizedBox(height: 8),
          _row(Icons.tune, 'Channel: ${booking.channelLabel}'),
          if (booking.createdAt != null) ...[
            const SizedBox(height: 8),
            _row(Icons.event_available,
                'Dibuat: ${Formatters.dateTime(booking.createdAt!)}'),
          ],
          if (booking.nomorAntrian != null) ...[
            const SizedBox(height: 8),
            _row(Icons.confirmation_num_outlined,
                'No. Antrian ${booking.nomorAntrian}'),
          ],
          if (canCancel) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  await ref.read(bookingRepositoryProvider).cancel(booking.id);
                  // Cancelled booking leaves the Aktif tab and joins Riwayat.
                  ref.read(bookingListProvider(BookingGroup.aktif).notifier)
                      .refresh();
                  ref.read(bookingListProvider(BookingGroup.riwayat).notifier)
                      .refresh();
                },
                style:
                    TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text('Batalkan'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textPrimary)),
          ),
        ],
      );
}
