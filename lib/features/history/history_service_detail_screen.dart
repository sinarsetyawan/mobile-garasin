import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';

class HistoryServiceDetailScreen extends StatelessWidget {
  const HistoryServiceDetailScreen({super.key, required this.history});

  final ServiceHistory history;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Service')),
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
                  ],
                ),
                const SizedBox(height: 12),
                _info('Tanggal', Formatters.dateFull(history.tanggal)),
                _info('Bengkel', history.tenantNama),
                _info('Kendaraan',
                    '${history.vehicle.label} (${history.vehicle.platNomor})'),
                _info('Mekanik', history.mekanik),
                _info('KM Kendaraan', Formatters.km(history.kmServis)),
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
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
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
          ),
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
