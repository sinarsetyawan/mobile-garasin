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
          _SaleHeaderCard(sale: sale),
          const SizedBox(height: 12),
          _SaleInfoCard(sale: sale),
          for (final item in sale.items) ...[
            const SizedBox(height: 12),
            _BarangLineCard(item: item),
          ],
          const SizedBox(height: 12),
          _SaleCostSummaryCard(sale: sale),
          const SizedBox(height: 12),
          _NotesCard(keterangan: sale.keterangan),
          const SizedBox(height: 12),
          const _ThankYouFooter(),
        ],
      ),
    );
  }
}

class _SaleHeaderCard extends StatelessWidget {
  const _SaleHeaderCard({required this.sale});

  final SaleHistory sale;

  @override
  Widget build(BuildContext context) {
    final payLabel = paymentStatusLabel(sale.statusPembayaran);

    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.receipt_long_outlined,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  sale.noFaktur,
                  maxLines: 2,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    height: 1.35,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (sale.statusPembayaran.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                StatusChip(
                  label: payLabel,
                  color: paymentStatusColor(sale.statusPembayaran),
                  icon: _successIcon(payLabel),
                  dense: true,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SaleInfoCard extends StatelessWidget {
  const _SaleInfoCard({required this.sale});

  final SaleHistory sale;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          _InfoIconRow(
            icon: Icons.calendar_today_outlined,
            label: 'Tanggal',
            value:
                '${Formatters.dateFull(sale.tanggal)} • ${Formatters.time(sale.tanggal)}',
          ),
          if (sale.pelangganNama.isNotEmpty)
            _InfoIconRow(
              icon: Icons.person_outline,
              label: 'Pelanggan',
              value: sale.pelangganNama,
            ),
          if (sale.pelangganHp.isNotEmpty)
            _InfoIconRow(
              icon: Icons.phone_outlined,
              label: 'No. HP',
              value: sale.pelangganHp,
            ),
          if (sale.pelangganEmail.isNotEmpty)
            _InfoIconRow(
              icon: Icons.mail_outline,
              label: 'Email',
              value: sale.pelangganEmail,
            ),
          if (sale.pelangganAlamat.isNotEmpty)
            _InfoIconRow(
              icon: Icons.location_on_outlined,
              label: 'Alamat',
              value: sale.pelangganAlamat,
            ),
          if (sale.tenantNama.isNotEmpty)
            _InfoIconRow(
              icon: Icons.store_mall_directory_outlined,
              label: 'Bengkel',
              value: sale.tenantNama,
            ),
        ],
      ),
    );
  }
}

class _InfoIconRow extends StatelessWidget {
  const _InfoIconRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    height: 1.35,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarangLineCard extends StatelessWidget {
  const _BarangLineCard({required this.item});

  final SaleItem item;

  @override
  Widget build(BuildContext context) {
    return _LineItemCard(
      accentColor: AppColors.info,
      icon: Icons.inventory_2_outlined,
      iconBg: AppColors.royalBlue.withValues(alpha: 0.1),
      iconColor: AppColors.royalBlue,
      category: 'Barang',
      name: item.nama,
      subLines: [
        if (item.kodeBarang != null) item.kodeBarang!,
        'Qty: ${item.qty}  •  @ ${Formatters.rupiah(item.harga)}',
      ],
      price: item.total,
    );
  }
}

class _LineItemCard extends StatelessWidget {
  const _LineItemCard({
    required this.accentColor,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.category,
    required this.name,
    required this.subLines,
    required this.price,
  });

  final Color accentColor;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String category;
  final String name;
  final List<String> subLines;
  final double price;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 16,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(16),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: iconBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: iconColor, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          for (final line in subLines) ...[
                            const SizedBox(height: 2),
                            Text(
                              line,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 1,
                      height: 48,
                      color: AppColors.border,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      Formatters.rupiah(price),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaleCostSummaryCard extends StatelessWidget {
  const _SaleCostSummaryCard({required this.sale});

  final SaleHistory sale;

  double get _subtotal => sale.subtotal > 0 ? sale.subtotal : sale.total;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calculate_outlined,
                  size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text(
                'Rincian Biaya',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _AmountRow('Subtotal Barang', _subtotal),
          if (sale.diskon > 0)
            _AmountRow(
              'Diskon${sale.diskonPersen > 0 ? ' (${Formatters.number(sale.diskonPersen)}%)' : ''}',
              -sale.diskon,
            ),
          if (sale.nominalPromo > 0)
            _AmountRow(
              'Promo${sale.promoNama.isNotEmpty ? ' (${sale.promoNama})' : ''}',
              -sale.nominalPromo,
            ),
          if (sale.nilaiPajak > 0)
            _AmountRow(
              sale.pajakPersen > 0
                  ? 'Pajak (${Formatters.number(sale.pajakPersen)}%)'
                  : 'Pajak',
              sale.nilaiPajak,
            ),
          if (sale.feePlatform > 0)
            _AmountRow('Fee Platform', sale.feePlatform),
          if (sale.pembulatan != 0)
            _AmountRow('Pembulatan', sale.pembulatan),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                Formatters.rupiah(sale.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (sale.metodeBayar.isNotEmpty || sale.nominalDiterima > 0) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            if (sale.metodeBayar.isNotEmpty)
              _AmountRowText('Metode Bayar', sale.metodeBayar.toUpperCase()),
            if (sale.nominalDiterima > 0)
              _AmountRow('Dibayarkan', sale.nominalDiterima),
            if (sale.nominalDiterima > 0)
              _AmountRow('Kembalian', sale.kembalian),
          ],
        ],
      ),
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.keterangan});

  final String keterangan;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.sticky_note_2_outlined,
                  size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              const Text(
                'Catatan',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            keterangan.isNotEmpty ? keterangan : '-',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.value);

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return _AmountRowText(label, Formatters.rupiah(value));
  }
}

class _AmountRowText extends StatelessWidget {
  const _AmountRowText(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThankYouFooter extends StatelessWidget {
  const _ThankYouFooter();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined,
                  size: 22, color: AppColors.primary),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Terima kasih telah mempercayakan layanan Anda kepada kami.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: Opacity(
              opacity: 0.08,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(
                  12,
                  (_) => Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData? _successIcon(String label) {
  switch (label.toLowerCase()) {
    case 'selesai':
    case 'lunas':
    case 'dikonfirmasi':
      return Icons.check_circle_outline;
    default:
      return null;
  }
}
