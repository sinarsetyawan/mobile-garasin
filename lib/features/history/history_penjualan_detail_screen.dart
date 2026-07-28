import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';

class HistoryPenjualanDetailScreen extends StatelessWidget {
  const HistoryPenjualanDetailScreen({super.key, required this.sale});

  final SaleHistory sale;

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      title: 'Detail Penjualan',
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
                      child: Text(sale.noFaktur,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                    if (sale.statusPembayaran.isNotEmpty)
                      StatusChip(
                        label: paymentStatusLabel(sale.statusPembayaran),
                        color: paymentStatusColor(sale.statusPembayaran),
                        dense: true,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _info('Tanggal',
                    '${Formatters.dateFull(sale.tanggal)} • ${Formatters.time(sale.tanggal)}'),
                if (sale.pelangganNama.isNotEmpty)
                  _info('Pelanggan', sale.pelangganNama),
                if (sale.pelangganHp.isNotEmpty)
                  _info('No. HP', sale.pelangganHp),
                if (sale.pelangganEmail.isNotEmpty)
                  _info('Email', sale.pelangganEmail),
                if (sale.pelangganAlamat.isNotEmpty)
                  _info('Alamat', sale.pelangganAlamat),
                if (sale.tenantNama.isNotEmpty)
                  _info('Bengkel', sale.tenantNama),
              ],
            ),
          ),
          if (sale.items.isNotEmpty) ...[
            const SizedBox(height: 16),
            _itemSection(),
          ],
          const SizedBox(height: 16),
          _paymentSection(),
          if (sale.keterangan.isNotEmpty) ...[
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Catatan',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14.5)),
                  const SizedBox(height: 8),
                  Text(sale.keterangan,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _itemSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Daftar Barang',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
          const SizedBox(height: 12),
          for (final it in sale.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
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
                        Text(
                          'Qty: ${it.qty}  •  @ ${Formatters.rupiah(it.harga)}',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Text(Formatters.rupiah(it.total),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Rincian: subtotal, diskon, promo, pajak, fee platform, total, pembulatan,
  /// grand total, lalu metode bayar + nominal masuk + kembalian.
  Widget _paymentSection() {
    final subtotal = sale.subtotal > 0 ? sale.subtotal : sale.total;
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
          _amountRow('Subtotal Barang', subtotal),
          if (sale.diskon > 0)
            _amountRow(
                'Diskon${sale.diskonPersen > 0 ? ' (${Formatters.number(sale.diskonPersen)}%)' : ''}',
                -sale.diskon),
          if (sale.nominalPromo > 0)
            _amountRow(
                'Promo${sale.promoNama.isNotEmpty ? ' (${sale.promoNama})' : ''}',
                -sale.nominalPromo),
          if (sale.nilaiPajak > 0)
            _amountRow(
                'Pajak${sale.pajakPersen > 0 ? ' (${Formatters.number(sale.pajakPersen)}%)' : ''}',
                sale.nilaiPajak),
          if (sale.feePlatform > 0)
            _amountRow('Fee Platform', sale.feePlatform),
          if (sale.pembulatan != 0)
            _amountRow('Pembulatan', sale.pembulatan),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              Text(
                Formatters.rupiah(sale.total),
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: AppColors.primary),
              ),
            ],
          ),
          if (sale.metodeBayar.isNotEmpty || sale.nominalDiterima > 0) ...[
            const SizedBox(height: 12),
            const Divider(height: 8),
            const SizedBox(height: 8),
            if (sale.metodeBayar.isNotEmpty)
              _amountRowText('Metode Bayar', sale.metodeBayar.toUpperCase()),
            if (sale.nominalDiterima > 0)
              _amountRow('Nominal Masuk', sale.nominalDiterima),
            if (sale.nominalDiterima > 0)
              _amountRow('Kembalian', sale.kembalian),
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
