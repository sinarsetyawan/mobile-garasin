import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_helper.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import 'checkin_scan_screen.dart';
import 'widgets/booking_qr_dialog.dart';

class BookingListScreen extends StatelessWidget {
  const BookingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: GradientScaffold(
        title: 'Booking Saya',
        showBack: false,
        headerChild: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: TabBar(
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
            ),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            tabs: const [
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
  @override
  bool get wantKeepAlive => true;

  /// Triggers the next page once scrolled near the bottom. Uses scroll
  /// notifications (rather than a ScrollController listener) so it fires
  /// reliably even on the initially-onstage tab inside a kept-alive TabBarView.
  bool _onScrollNotification(ScrollNotification n) {
    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 300) {
      ref.read(bookingListProvider(widget.group).notifier).loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = ref.watch(bookingListProvider(widget.group));
    return state.when(
      loading: () => const SkeletonList(),
      error: (e, _) => ErrorRetry(
        error: e,
        onRetry: () => ref.invalidate(bookingListProvider(widget.group)),
      ),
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
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScrollNotification,
            child: ListView.separated(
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
          ),
        );
      },
    );
  }
}

class _BookingCard extends ConsumerStatefulWidget {
  const _BookingCard({required this.booking});
  final Booking booking;

  @override
  ConsumerState<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends ConsumerState<_BookingCard> {
  bool _busy = false;

  Booking get booking => widget.booking;

  /// Resolves the device's current GPS position, requesting permission and
  /// ensuring location services are on. Returns `null` (and shows a message) if
  /// unavailable, so check-in can abort gracefully.
  Future<Position?> _currentPosition() async {
    try {
      return await currentPosition();
    } on LocationException catch (e) {
      if (mounted) _snack(e.message, AppColors.danger);
      return null;
    }
  }

  /// Opens the camera scanner, validates the QR against this booking's branch,
  /// then calls the check-in endpoint.
  Future<void> _checkIn() async {
    // Ambil GPS dulu (sebelum scan) supaya koordinat emulator/device yang
    // baru di-set langsung dipakai, bukan cache dari sesi sebelumnya.
    final pos = await _currentPosition();
    if (!mounted || pos == null) return;

    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CheckinScanScreen()),
    );
    if (code == null || !mounted) return;

    final expected = booking.kodeCabang;
    if (expected == null ||
        code.trim().toUpperCase() != expected.trim().toUpperCase()) {
      _snack('QR bukan untuk cabang booking ini.', AppColors.danger);
      return;
    }

    setState(() => _busy = true);
    try {
      final updated = await ref.read(bookingRepositoryProvider).checkIn(
            booking.id,
            code.trim(),
            lat: pos.latitude,
            lng: pos.longitude,
          );
      // Still BOOKED → CHECKIN, so the booking remains in the Aktif tab.
      ref.read(bookingListProvider(BookingGroup.aktif).notifier).refresh();
      if (!mounted) return;
      final antrian = updated.nomorAntrian;
      _snack(
        antrian != null
            ? 'Check-in berhasil. No. antrian $antrian'
            : 'Check-in berhasil.',
        AppColors.success,
      );
    } catch (e) {
      if (!mounted) return;
      _snack('$e', AppColors.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan Booking'),
        content: const Text('Apakah Anda yakin ingin membatalkan booking ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed == true) await _cancel();
  }

  Future<void> _cancel() async {
    setState(() => _busy = true);
    try {
      await ref.read(bookingRepositoryProvider).cancel(booking.id);
      // Cancelled booking leaves the Aktif tab and joins Riwayat.
      ref.read(bookingListProvider(BookingGroup.aktif).notifier).refresh();
      ref.read(bookingListProvider(BookingGroup.riwayat).notifier).refresh();
    } catch (e) {
      if (!mounted) return;
      _snack('$e', AppColors.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  void _showBookingQr() {
    final kode = booking.kodeBooking;
    if (kode == null) return;
    showBookingQrDialog(
      context,
      kodeBooking: kode,
      subtitle: booking.bengkelNama,
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCancel = booking.status.canCancel;
    final canCheckin = booking.status.canCheckin && booking.kodeCabang != null;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (booking.kodeBooking != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.confirmation_number_outlined,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kode Booking',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                        Text(
                          booking.kodeBooking!,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            letterSpacing: 0.4,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  BookingQrPreview(
                    kodeBooking: booking.kodeBooking!,
                    onTap: _showBookingQr,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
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
                color: booking.status.color,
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
          if (booking.layananItems.isNotEmpty) ...[
            const SizedBox(height: 8),
            _row(
              Icons.build_outlined,
              booking.layananItems
                  .map((l) {
                    final parts = <String>[
                      l.namaLayanan,
                      if (l.kodeLayanan.isNotEmpty) '(${l.kodeLayanan})',
                      if (l.durasi != null) Formatters.durasi(l.durasi),
                      Formatters.rupiah(l.hargaLayanan),
                    ];
                    return parts.join(' • ');
                  })
                  .join('\n'),
            ),
            if (booking.estimasiPengerjaanMenit > 0) ...[
              const SizedBox(height: 8),
              _row(
                Icons.timer_outlined,
                'Estimasi pengerjaan: ${Formatters.durasi(booking.estimasiPengerjaanMenit)}',
              ),
            ],
          ],
          if (booking.keluhan != null) ...[
            const SizedBox(height: 8),
            _row(Icons.report_problem_outlined, 'Keluhan: ${booking.keluhan}'),
          ],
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
          if (canCheckin || canCancel) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (canCancel)
                  TextButton(
                    onPressed: _busy ? null : _confirmCancel,
                    style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger),
                    child: const Text('Batalkan'),
                  ),
                if (canCheckin) ...[
                  const SizedBox(width: 4),
                  FilledButton.icon(
                    onPressed: _busy ? null : _checkIn,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.qr_code_scanner, size: 18),
                    label: const Text('Check-in'),
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary),
                  ),
                ],
              ],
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
