import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/gradient_header.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

/// Booking flow: Bengkel -> Tanggal -> Konfirmasi.
class BookingCreateScreen extends ConsumerStatefulWidget {
  const BookingCreateScreen({super.key});

  @override
  ConsumerState<BookingCreateScreen> createState() =>
      _BookingCreateScreenState();
}

class _BookingCreateScreenState extends ConsumerState<BookingCreateScreen> {
  int _step = 0;
  Bengkel? _bengkel;
  DateTime? _tanggal;
  bool _submitting = false;

  static const _titles = [
    'Pilih Bengkel',
    'Pilih Tanggal',
    'Konfirmasi Booking',
  ];

  bool get _canNext => switch (_step) {
        0 => _bengkel != null,
        1 => _tanggal != null,
        _ => true,
      };

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _submit();
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
    } else {
      context.pop();
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ref
          .read(bookingRepositoryProvider)
          .create(_bengkel!.id, _tanggal!);
      // New bookings are always BOOKED → they belong to the Aktif tab.
      ref.read(bookingListProvider(BookingGroup.aktif).notifier).refresh();
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSuccess();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _showSuccess() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle,
                color: AppColors.success, size: 64),
            const SizedBox(height: 16),
            const Text('Booking Berhasil',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Booking Anda menunggu konfirmasi bengkel.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Selesai',
              onPressed: () {
                Navigator.of(context).pop();
                context.pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      title: _titles[_step],
      subtitle: 'Langkah ${_step + 1} dari 3',
      leading: HeaderIconButton(
        icon: Icons.arrow_back_rounded,
        tooltip: 'Kembali',
        onTap: _back,
      ),
      headerChild: _StepIndicator(current: _step, total: 3),
      body: Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _buildStep(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: GradientButton(
              label: _step == 2 ? 'Konfirmasi Booking' : 'Lanjut',
              loading: _submitting,
              onPressed: _canNext ? _next : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    return KeyedSubtree(
      key: ValueKey(_step),
      child: switch (_step) {
        0 => _bengkelStep(),
        1 => _dateStep(),
        _ => _confirmStep(),
      },
    );
  }

  Widget _bengkelStep() {
    final bengkel = ref.watch(bengkelProvider);
    return bengkel.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorRetry(
        error: e,
        onRetry: () => ref.invalidate(bengkelProvider),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Belum ada bengkel yang tersedia.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (final b in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SelectCard(
                  selected: _bengkel?.id == b.id,
                  onTap: () => setState(() => _bengkel = b),
                  leading: Icons.store_mall_directory,
                  title: b.namaCabang,
                  subtitle: b.alamat.isEmpty ? '-' : b.alamat,
                  info: [
                    if (b.kodeCabang.isNotEmpty) 'Kode: ${b.kodeCabang}',
                    if (b.telepon != null) 'Telp: ${b.telepon}',
                  ].join('  •  '),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _dateStep() {
    return Padding(
      key: const ValueKey(1),
      padding: const EdgeInsets.all(8),
      child: CalendarDatePicker(
        initialDate: _tanggal ?? DateTime.now().add(const Duration(days: 1)),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 60)),
        onDateChanged: (d) => setState(() => _tanggal = d),
      ),
    );
  }

  Widget _confirmStep() {
    return ListView(
      key: const ValueKey(2),
      padding: const EdgeInsets.all(20),
      children: [
        GlassCard(
          child: Column(
            children: [
              _confirmRow('Bengkel', _bengkel!.namaCabang),
              if (_bengkel!.kodeCabang.isNotEmpty)
                _confirmRow('Kode Cabang', _bengkel!.kodeCabang),
              if (_bengkel!.alamat.isNotEmpty)
                _confirmRow('Alamat', _bengkel!.alamat),
              _confirmRow('Tanggal', Formatters.dateFull(_tanggal!)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Booking akan berstatus menunggu hingga dikonfirmasi bengkel.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
        ),
      ],
    );
  }

  Widget _confirmRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 100,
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

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.current, required this.total});
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    // Tampil di atas header gradient, jadi memakai warna on-dark.
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Container(
              height: 5,
              margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
              decoration: BoxDecoration(
                color: i <= current
                    ? AppColors.secondary
                    : Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}

class _SelectCard extends StatelessWidget {
  const _SelectCard({
    required this.selected,
    required this.onTap,
    required this.leading,
    required this.title,
    required this.subtitle,
    this.info,
  });

  final bool selected;
  final VoidCallback onTap;
  final IconData leading;
  final String title;
  final String subtitle;
  final String? info;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      border: selected
          ? Border.all(color: AppColors.primary, width: 1.6)
          : Border.all(color: AppColors.border),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(leading, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14.5)),
                const SizedBox(height: 3),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12.5)),
                if (info != null && info!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(info!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11.5)),
                ],
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: selected ? AppColors.primary : AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
