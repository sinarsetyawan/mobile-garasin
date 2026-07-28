import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class HistoryServiceDetailScreen extends ConsumerWidget {
  const HistoryServiceDetailScreen({super.key, required this.history});

  final ServiceHistory history;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GradientScaffold(
      title: 'Detail Service',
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
                      child: Text(history.kodeTransaksi,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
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
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 14),
                _info('Tanggal',
                    '${Formatters.dateFull(history.tanggal)} • ${Formatters.time(history.tanggal)}'),
                _info('Tenant', history.tenantNama),
                if (history.namaCabang.isNotEmpty)
                  _info('Cabang', history.namaCabang),
                _info('Kendaraan',
                    '${history.vehicle.label} (${history.vehicle.platNomor})'),
                _info('KM Kendaraan', Formatters.km(history.kmServis)),
                if (history.namaKasir.isNotEmpty)
                  _info('Kasir', history.namaKasir),
                if (history.keluhan.isNotEmpty)
                  _info('Keluhan', history.keluhan),
              ],
            ),
          ),
          if (history.jasa.isNotEmpty) ...[
            const SizedBox(height: 16),
            _itemSection('Jasa', history.jasa),
          ],
          if (history.sparepart.isNotEmpty) ...[
            const SizedBox(height: 16),
            _itemSection('Sparepart', history.sparepart),
          ],
          if (history.fotoUrls.isNotEmpty) ...[
            const SizedBox(height: 16),
            _photoSection(),
          ],
          const SizedBox(height: 16),
          _paymentSection(),
          if (history.status == BookingStatus.done) ...[
            const SizedBox(height: 20),
            _feedbackButton(context, ref),
          ],
        ],
      ),
    );
  }

  /// Tombol feedback: "Lihat Feedback" bila sudah dinilai (→ halaman hasil),
  /// atau "Beri Feedback" bila belum (→ form). Saat status masih dimuat,
  /// tampilkan default "Beri Feedback".
  Widget _feedbackButton(BuildContext context, WidgetRef ref) {
    final async = ref.watch(feedbackDetailProvider(history.id));
    final hasFeedback = async.value != null;
    return GradientButton(
      label: hasFeedback ? 'Lihat Feedback' : 'Beri Feedback',
      icon: hasFeedback ? Icons.visibility_outlined : Icons.rate_review_outlined,
      onPressed: () => context.push(
        hasFeedback ? Routes.feedbackDetail : Routes.feedbackCreate,
        extra: history.id,
      ),
    );
  }

  /// Rincian pembayaran: subtotal jasa/barang, diskon, promo, pajak, fee
  /// platform, total, lalu metode bayar + nominal masuk + kembalian.
  Widget _paymentSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Rincian Biaya',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
          const SizedBox(height: 12),
          if (history.subtotalLayanan > 0)
            _amountRow('Subtotal Jasa', history.subtotalLayanan),
          if (history.subtotalBarang > 0)
            _amountRow('Subtotal Barang', history.subtotalBarang),
          if (history.diskon > 0)
            _amountRow(
                'Diskon${history.diskonPersen > 0 ? ' (${Formatters.number(history.diskonPersen)}%)' : ''}',
                -history.diskon),
          if (history.nominalPromo > 0)
            _amountRow(
                'Promo${history.promoNama.isNotEmpty ? ' (${history.promoNama})' : ''}',
                -history.nominalPromo),
          if (history.pajak > 0) _amountRow('Pajak', history.pajak),
          if (history.feePlatform > 0)
            _amountRow('Fee Platform', history.feePlatform),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Biaya',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              Text(
                Formatters.rupiah(history.total),
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppColors.primary),
              ),
            ],
          ),
          if (history.metodeBayar.isNotEmpty ||
              history.nominalDiterima > 0) ...[
            const SizedBox(height: 12),
            const Divider(height: 8),
            const SizedBox(height: 8),
            if (history.metodeBayar.isNotEmpty)
              _amountRowText('Metode Bayar', history.metodeBayar),
            if (history.nominalDiterima > 0)
              _amountRow('Nominal Masuk', history.nominalDiterima),
            if (history.nominalDiterima > 0)
              _amountRow('Kembalian', history.kembalian),
          ],
        ],
      ),
    );
  }

  Widget _amountRow(String label, double value) =>
      _amountRowText(label, Formatters.rupiah(value));

  Widget _amountRowText(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13)),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13.5)),
          ],
        ),
      );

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

  /// "2 Pcs x Rp 45.000" — includes the unit (satuan) for barang/sparepart.
  String _itemQtyLabel(ServiceItem it) {
    final qty = it.satuan != null ? '${it.qty} ${it.satuan}' : '${it.qty}';
    return '$qty x ${Formatters.rupiah(it.harga)}';
  }

  Widget _itemSection(String title, List<ServiceItem> items) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 14.5)),
          const SizedBox(height: 12),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.nama,
                            style: const TextStyle(fontSize: 13.5)),
                        if (it.mekanik != null)
                          Text('Mekanik: ${it.mekanik}',
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11.5)),
                        if (it.kodeBarang != null)
                          Text(it.kodeBarang!,
                              style: const TextStyle(
                                  color: AppColors.textMuted, fontSize: 11.5)),
                        if (it.qty > 1 || it.satuan != null)
                          Text(_itemQtyLabel(it),
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12)),
                      ],
                    ),
                  ),
                  Text(Formatters.rupiah(it.subtotal),
                      style:
                          const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _photoSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Foto Kendaraan',
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 14.5)),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, _) => Container(
                width: 80,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.image_outlined,
                    color: AppColors.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
