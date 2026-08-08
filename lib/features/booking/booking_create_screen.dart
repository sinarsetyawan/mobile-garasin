import 'dart:async';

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

/// Booking flow: Bengkel -> Layanan -> Tanggal -> Keluhan -> Konfirmasi.
class BookingCreateScreen extends ConsumerStatefulWidget {
  const BookingCreateScreen({super.key});

  @override
  ConsumerState<BookingCreateScreen> createState() =>
      _BookingCreateScreenState();
}

class _BookingCreateScreenState extends ConsumerState<BookingCreateScreen> {
  static const _stepCount = 5;
  static const _layananPageSize = 20;

  int _step = 0;
  Bengkel? _bengkel;
  final Set<String> _selectedLayananIds = {};
  final Map<String, PublishedLayanan> _selectedLayananById = {};
  DateTime? _tanggal;
  final _keluhanController = TextEditingController();
  final _layananSearchController = TextEditingController();
  String _layananSearchQuery = '';
  Timer? _layananSearchDebounce;
  List<PublishedLayanan> _layananItems = [];
  int _layananPage = 0;
  int _layananTotal = 0;
  bool _layananHasMore = false;
  bool _layananLoading = false;
  bool _layananLoadingMore = false;
  Object? _layananError;
  bool _submitting = false;

  static const _titles = [
    'Pilih Bengkel',
    'Pilih Layanan',
    'Pilih Tanggal',
    'Keluhan',
    'Konfirmasi Booking',
  ];

  @override
  void dispose() {
    _layananSearchDebounce?.cancel();
    _keluhanController.dispose();
    _layananSearchController.dispose();
    super.dispose();
  }

  bool get _canNext => switch (_step) {
        0 => _bengkel != null,
        2 => _tanggal != null,
        _ => true,
      };

  void _next() {
    if (_step < _stepCount - 1) {
      final nextStep = _step + 1;
      setState(() => _step = nextStep);
      if (nextStep == 1 && _bengkel != null && _layananPage == 0) {
        _fetchLayanan(reset: true);
      }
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

  List<PublishedLayanan> get _selectedLayanan => _selectedLayananIds
      .map((id) => _selectedLayananById[id])
      .whereType<PublishedLayanan>()
      .toList();

  int get _totalDurasiMenit =>
      _selectedLayanan.fold(0, (sum, l) => sum + (l.durasi ?? 0));

  void _resetLayananList() {
    _layananItems = [];
    _layananPage = 0;
    _layananTotal = 0;
    _layananHasMore = false;
    _layananLoading = false;
    _layananLoadingMore = false;
    _layananError = null;
  }

  void _onLayananSearchChanged(String value) {
    setState(() => _layananSearchQuery = value);
    _layananSearchDebounce?.cancel();
    _layananSearchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _fetchLayanan(reset: true);
    });
  }

  void _clearLayananSearch() {
    _layananSearchDebounce?.cancel();
    _layananSearchController.clear();
    setState(() => _layananSearchQuery = '');
    _fetchLayanan(reset: true);
  }

  Future<void> _fetchLayanan({bool reset = false}) async {
    if (_bengkel == null) return;
    if (reset) {
      if (_layananLoading) return;
      setState(() {
        _layananLoading = true;
        _layananError = null;
        _layananPage = 0;
        _layananItems = [];
        _layananHasMore = false;
        _layananTotal = 0;
      });
    } else {
      if (_layananLoadingMore || !_layananHasMore || _layananLoading) return;
      setState(() => _layananLoadingMore = true);
    }

    final page = reset ? 1 : _layananPage + 1;
    try {
      final result = await ref.read(bookingRepositoryProvider).fetchPublishedLayanan(
            _bengkel!.id,
            page: page,
            limit: _layananPageSize,
            query: _layananSearchQuery.trim().isEmpty
                ? null
                : _layananSearchQuery.trim(),
          );
      if (!mounted) return;
      setState(() {
        _layananItems =
            reset ? result.items : [..._layananItems, ...result.items];
        _layananPage = result.page;
        _layananTotal = result.total;
        _layananHasMore = result.hasMore;
        _layananLoading = false;
        _layananLoadingMore = false;
        _layananError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _layananError = e;
        _layananLoading = false;
        _layananLoadingMore = false;
      });
    }
  }

  bool _onLayananScrollNotification(ScrollNotification n) {
    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
      _fetchLayanan();
    }
    return false;
  }

  void _toggleLayanan(PublishedLayanan layanan) {
    setState(() {
      if (_selectedLayananIds.contains(layanan.layananId)) {
        _selectedLayananIds.remove(layanan.layananId);
        _selectedLayananById.remove(layanan.layananId);
      } else {
        _selectedLayananIds.add(layanan.layananId);
        _selectedLayananById[layanan.layananId] = layanan;
      }
    });
  }

  String? get _keluhan {
    final text = _keluhanController.text.trim();
    return text.isEmpty ? null : text;
  }

  String _kodeBookingPreview() {
    if (_tanggal == null) return '-';
    final d = _tanggal!;
    final periode =
        '${d.year.toString().substring(2)}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
    return 'BK${periode}XX';
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ref.read(bookingRepositoryProvider).create(
            _bengkel!.id,
            _tanggal!,
            keluhan: _keluhan,
            layananIds: _selectedLayananIds.isEmpty
                ? null
                : _selectedLayananIds.toList(),
          );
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
      subtitle: 'Langkah ${_step + 1} dari $_stepCount',
      leading: HeaderIconButton(
        icon: Icons.arrow_back_rounded,
        tooltip: 'Kembali',
        onTap: _back,
      ),
      headerChild: _StepIndicator(current: _step, total: _stepCount),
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
              label: _step == _stepCount - 1 ? 'Konfirmasi Booking' : 'Lanjut',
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
        1 => _layananStep(),
        2 => _dateStep(),
        3 => _keluhanStep(),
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
                  onTap: () => setState(() {
                    _bengkel = b;
                    _selectedLayananIds.clear();
                    _selectedLayananById.clear();
                    _layananSearchQuery = '';
                    _layananSearchController.clear();
                    _resetLayananList();
                  }),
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

  Widget _layananStep() {
    if (_bengkel == null) {
      return const SizedBox.shrink();
    }

    if (_layananLoading && _layananItems.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_layananError != null && _layananItems.isEmpty) {
      return ErrorRetry(
        error: _layananError!,
        onRetry: () => _fetchLayanan(reset: true),
      );
    }

    if (_layananItems.isEmpty && _layananSearchQuery.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.build_circle_outlined,
                  size: 48, color: AppColors.textMuted.withValues(alpha: 0.6)),
              const SizedBox(height: 12),
              const Text(
                'Belum ada layanan tersedia di cabang ini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              const Text(
                'Anda tetap bisa lanjut tanpa memilih layanan.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              ),
            ],
          ),
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: _onLayananScrollNotification,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Pilih satu atau lebih layanan, atau lewati langkah ini.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          TextField(
            controller: _layananSearchController,
            onChanged: _onLayananSearchChanged,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Cari nama atau kode layanan...',
              hintStyle: const TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 22,
                color: AppColors.textSecondary,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 48,
                minHeight: 48,
              ),
              suffixIcon: _layananSearchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      color: AppColors.textSecondary,
                      onPressed: _clearLayananSearch,
                      tooltip: 'Hapus pencarian',
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: AppColors.border.withValues(alpha: 0.8),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          if (_layananTotal > 0) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Menampilkan ${_layananItems.length} dari $_layananTotal layanan',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (_layananSearchQuery.isNotEmpty && _layananItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Tidak ada layanan cocok dengan "$_layananSearchQuery".',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          for (final l in _layananItems)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _LayananSelectCard(
                selected: _selectedLayananIds.contains(l.layananId),
                onTap: () => _toggleLayanan(l),
                layanan: l,
              ),
            ),
          if (_layananLoadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _dateStep() {
    return Padding(
      key: const ValueKey(2),
      padding: const EdgeInsets.all(8),
      child: CalendarDatePicker(
        initialDate: _tanggal ?? DateTime.now().add(const Duration(days: 1)),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 60)),
        onDateChanged: (d) => setState(() => _tanggal = d),
      ),
    );
  }

  Widget _keluhanStep() {
    return ListView(
      key: const ValueKey(3),
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Ceritakan keluhan atau permintaan servis (opsional).',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: TextField(
            controller: _keluhanController,
            maxLines: 5,
            minLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Contoh: Rem depan berdecit saat rem mendadak...',
              border: InputBorder.none,
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }

  Widget _confirmStep() {
    final selected = _selectedLayanan;
    return ListView(
      key: const ValueKey(4),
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
              _confirmRow('Kode Booking', _kodeBookingPreview()),
              if (selected.isNotEmpty)
                _confirmRow(
                  'Layanan',
                  selected
                      .map((l) {
                        final parts = <String>[l.namaLayanan];
                        if (l.durasi != null) {
                          parts.add(Formatters.durasi(l.durasi));
                        }
                        parts.add(Formatters.rupiah(l.hargaLayanan));
                        return parts.join(' • ');
                      })
                      .join('\n'),
                )
              else
                _confirmRow('Layanan', '-'),
              if (selected.isNotEmpty && _totalDurasiMenit > 0)
                _confirmRow(
                  'Estimasi Pengerjaan',
                  Formatters.durasi(_totalDurasiMenit),
                ),
              _confirmRow('Keluhan', _keluhan ?? '-'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Kode booking final akan ditetapkan saat booking disimpan. '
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

class _LayananSelectCard extends StatelessWidget {
  const _LayananSelectCard({
    required this.selected,
    required this.onTap,
    required this.layanan,
  });

  final bool selected;
  final VoidCallback onTap;
  final PublishedLayanan layanan;

  @override
  Widget build(BuildContext context) {
    final durasi = layanan.durasi;
    return GlassCard(
      onTap: onTap,
      border: selected
          ? Border.all(color: AppColors.primary, width: 1.6)
          : Border.all(color: AppColors.border),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.build_outlined, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(layanan.namaLayanan,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14.5)),
                const SizedBox(height: 4),
                Text(
                  [
                    if (layanan.kodeLayanan.isNotEmpty)
                      'Kode: ${layanan.kodeLayanan}',
                    Formatters.rupiah(layanan.hargaLayanan),
                    if (durasi != null) Formatters.durasi(durasi),
                  ].join('  •  '),
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12.5),
                ),
              ],
            ),
          ),
          Icon(
            selected ? Icons.check_box : Icons.check_box_outline_blank,
            color: selected ? AppColors.primary : AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
