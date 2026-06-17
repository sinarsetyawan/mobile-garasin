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

class BookingListScreen extends ConsumerWidget {
  const BookingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(bookingsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Saya'),
        toolbarHeight: 64,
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
          if (list.isEmpty) {
            return const EmptyState(
              title: 'Belum Ada Booking',
              message: 'Buat booking servis pertama Anda sekarang.',
              icon: Icons.event_busy,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(bookingsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) => _BookingCard(booking: list[i]),
            ),
          );
        },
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.vehicle.label,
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
          const SizedBox(height: 4),
          Text(booking.vehicle.platNomor,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12.5)),
          const Divider(height: 22),
          _row(Icons.store_mall_directory, booking.tenantNama),
          const SizedBox(height: 8),
          _row(Icons.build_outlined,
              booking.layanan.map((l) => l.namaLayanan).join(', ')),
          const SizedBox(height: 8),
          _row(Icons.schedule,
              '${Formatters.date(booking.tanggal)} • ${booking.jam}'),
          if (booking.nomorAntrian != null) ...[
            const SizedBox(height: 8),
            _row(Icons.confirmation_num_outlined,
                'No. Antrian ${booking.nomorAntrian}'),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                Formatters.rupiah(booking.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.primary,
                ),
              ),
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
