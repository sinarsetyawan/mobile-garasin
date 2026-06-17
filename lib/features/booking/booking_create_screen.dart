import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_button.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

/// Multi-step booking flow:
/// Kendaraan -> Bengkel -> Layanan -> Tanggal -> Jam -> Konfirmasi.
class BookingCreateScreen extends ConsumerStatefulWidget {
  const BookingCreateScreen({super.key});

  @override
  ConsumerState<BookingCreateScreen> createState() =>
      _BookingCreateScreenState();
}

class _BookingCreateScreenState extends ConsumerState<BookingCreateScreen> {
  int _step = 0;
  Vehicle? _vehicle;
  Tenant? _tenant;
  final Set<Layanan> _layanan = {};
  DateTime? _tanggal;
  String? _jam;
  bool _submitting = false;

  static const _titles = [
    'Pilih Kendaraan',
    'Pilih Bengkel',
    'Pilih Layanan',
    'Pilih Tanggal',
    'Pilih Jam',
    'Konfirmasi Booking',
  ];

  bool get _canNext => switch (_step) {
        0 => _vehicle != null,
        1 => _tenant != null,
        2 => _layanan.isNotEmpty,
        3 => _tanggal != null,
        4 => _jam != null,
        _ => true,
      };

  void _next() {
    if (_step < 5) {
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
    final booking = Booking(
      id: 'b${DateTime.now().millisecondsSinceEpoch}',
      tenantNama: _tenant!.nama,
      vehicle: _vehicle!,
      layanan: _layanan.toList(),
      tanggal: _tanggal!,
      jam: _jam!,
      status: BookingStatus.menunggu,
    );
    await ref.read(bookingRepositoryProvider).create(booking);
    ref.invalidate(bookingsProvider);
    if (!mounted) return;
    setState(() => _submitting = false);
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
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_step]),
        leading: IconButton(
            onPressed: _back, icon: const Icon(Icons.arrow_back)),
      ),
      body: Column(
        children: [
          _StepIndicator(current: _step, total: 6),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _buildStep(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: GradientButton(
              label: _step == 5 ? 'Konfirmasi Booking' : 'Lanjut',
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
        0 => _vehicleStep(),
        1 => _tenantStep(),
        2 => _layananStep(),
        3 => _dateStep(),
        4 => _timeStep(),
        _ => _confirmStep(),
      },
    );
  }

  Widget _vehicleStep() {
    final vehicles = ref.watch(vehiclesProvider);
    return vehicles.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (list) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final v in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SelectCard(
                selected: _vehicle?.id == v.id,
                onTap: () => setState(() => _vehicle = v),
                leading: Icons.directions_car_filled,
                title: v.label,
                subtitle: '${v.platNomor} • ${Formatters.km(v.kmTerakhir)}',
              ),
            ),
        ],
      ),
    );
  }

  Widget _tenantStep() {
    final tenants = ref.watch(sessionProvider).tenants;
    return ListView(
      key: const ValueKey(1),
      padding: const EdgeInsets.all(20),
      children: [
        for (final t in tenants)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SelectCard(
              selected: _tenant?.id == t.id,
              onTap: () => setState(() => _tenant = t),
              leading: Icons.store_mall_directory,
              title: t.nama,
              subtitle: t.alamat,
            ),
          ),
      ],
    );
  }

  Widget _layananStep() {
    final services = ref.watch(servicesProvider);
    return services.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (list) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final l in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SelectCard(
                selected: _layanan.contains(l),
                multi: true,
                onTap: () => setState(() {
                  _layanan.contains(l)
                      ? _layanan.remove(l)
                      : _layanan.add(l);
                }),
                leading: Icons.build_circle_outlined,
                title: l.namaLayanan,
                subtitle:
                    '${l.durasiMenit} menit • ${Formatters.rupiah(l.harga)}',
              ),
            ),
        ],
      ),
    );
  }

  Widget _dateStep() {
    return Padding(
      key: const ValueKey(3),
      padding: const EdgeInsets.all(8),
      child: CalendarDatePicker(
        initialDate: _tanggal ?? DateTime.now().add(const Duration(days: 1)),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 60)),
        onDateChanged: (d) => setState(() => _tanggal = d),
      ),
    );
  }

  Widget _timeStep() {
    final times = ref.watch(
        FutureProvider((ref) => ref
            .watch(bookingRepositoryProvider)
            .availableTimes(_tanggal ?? DateTime.now())));
    return times.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (list) => GridView.count(
        padding: const EdgeInsets.all(20),
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.2,
        children: [
          for (final t in list)
            GestureDetector(
              onTap: () => setState(() => _jam = t),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _jam == t
                      ? AppColors.primary
                      : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _jam == t
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
                child: Text(
                  t,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color:
                        _jam == t ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _confirmStep() {
    final total = _layanan.fold<double>(0, (s, l) => s + l.harga);
    return ListView(
      key: const ValueKey(5),
      padding: const EdgeInsets.all(20),
      children: [
        GlassCard(
          child: Column(
            children: [
              _confirmRow('Kendaraan', _vehicle!.label),
              _confirmRow('Plat Nomor', _vehicle!.platNomor),
              _confirmRow('Bengkel', _tenant!.nama),
              _confirmRow('Tanggal', Formatters.dateFull(_tanggal!)),
              _confirmRow('Jam', _jam!),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Layanan',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              for (final l in _layanan)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(l.namaLayanan)),
                      Text(Formatters.rupiah(l.harga)),
                    ],
                  ),
                ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Estimasi Total',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    Formatters.rupiah(total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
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
                  style:
                      const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
                decoration: BoxDecoration(
                  color: i <= current
                      ? AppColors.primary
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      ),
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
    this.multi = false,
  });

  final bool selected;
  final VoidCallback onTap;
  final IconData leading;
  final String title;
  final String subtitle;
  final bool multi;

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
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14.5)),
                const SizedBox(height: 3),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12.5)),
              ],
            ),
          ),
          Icon(
            multi
                ? (selected
                    ? Icons.check_box
                    : Icons.check_box_outline_blank)
                : (selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked),
            color: selected ? AppColors.primary : AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
