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

/// Statuses considered active (upcoming) vs riwayat (finished/cancelled).
const _activeStatuses = {
  BookingStatus.menunggu,
  BookingStatus.dikonfirmasi,
  BookingStatus.diproses,
};

class BookingListScreen extends ConsumerWidget {
  const BookingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(bookingsProvider);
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
        body: bookings.when(
          loading: () => const SkeletonList(),
          error: (e, _) => Center(child: Text('$e')),
          data: (list) {
            final aktif =
                list.where((b) => _activeStatuses.contains(b.status)).toList();
            final riwayat =
                list.where((b) => !_activeStatuses.contains(b.status)).toList();
            return TabBarView(
              children: [
                _BookingTab(
                  bookings: aktif,
                  emptyTitle: 'Belum Ada Booking Aktif',
                  emptyMessage: 'Buat booking servis pertama Anda sekarang.',
                ),
                _BookingTab(
                  bookings: riwayat,
                  emptyTitle: 'Belum Ada Riwayat',
                  emptyMessage:
                      'Booking yang sudah selesai atau dibatalkan akan tampil di sini.',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BookingTab extends ConsumerWidget {
  const _BookingTab({
    required this.bookings,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final List<Booking> bookings;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (bookings.isEmpty) {
      return EmptyState(
        title: emptyTitle,
        message: emptyMessage,
        icon: Icons.event_busy,
      );
    }
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(bookingsProvider),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        itemCount: bookings.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, i) => _BookingCard(booking: bookings[i]),
      ),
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
      onTap: () => context.push(Routes.bookingDetail, extra: booking),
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
          _row(Icons.schedule, Formatters.date(booking.tanggal)),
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
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Lihat detail',
                  style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600)),
              if (canCancel)
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(bookingRepositoryProvider)
                        .cancel(booking.id);
                    ref.invalidate(bookingsProvider);
                  },
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger),
                  child: const Text('Batalkan'),
                ),
            ],
          ),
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
