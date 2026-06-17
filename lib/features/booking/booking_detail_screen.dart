import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

/// Read-only preview of a single booking, opened from the booking list.
class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canCancel = booking.status == BookingStatus.menunggu ||
        booking.status == BookingStatus.dikonfirmasi;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Booking')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(booking.bengkelNama,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                    StatusChip(
                      label: booking.status.label,
                      color: statusColor(booking.status.label),
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (booking.bengkelAlamat != null)
                  _info('Alamat', booking.bengkelAlamat!),
                _info('Tanggal Service', Formatters.dateFull(booking.tanggal)),
                _info('Status', booking.status.label),
                if (booking.nomorAntrian != null)
                  _info('No. Antrian', booking.nomorAntrian!),
              ],
            ),
          ),
          if (canCancel) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final router = GoRouter.of(context);
                await ref.read(bookingRepositoryProvider).cancel(booking.id);
                ref.invalidate(bookingsProvider);
                messenger.showSnackBar(
                  const SnackBar(content: Text('Booking dibatalkan')),
                );
                router.pop();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Batalkan Booking'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _info(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13.5)),
            ),
          ],
        ),
      );
}
