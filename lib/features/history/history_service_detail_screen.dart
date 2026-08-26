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
          _TransactionHeaderCard(history: history),
          const SizedBox(height: 12),
          _TransactionInfoCard(history: history),
          for (final item in history.jasa) ...[
            const SizedBox(height: 12),
            _JasaLineCard(item: item),
          ],
          for (final item in history.sparepart) ...[
            const SizedBox(height: 12),
            _SparepartLineCard(item: item),
          ],
          if (history.fotoUrls.isNotEmpty) ...[
            const SizedBox(height: 12),
            _PhotoSection(fotoUrls: history.fotoUrls),
          ],
          const SizedBox(height: 12),
          _CostSummaryCard(history: history),
          const SizedBox(height: 12),
          const _ThankYouFooter(),
          if (history.status == BookingStatus.done) ...[
            const SizedBox(height: 20),
            _FeedbackButton(historyId: history.id),
          ],
        ],
      ),
    );
  }
}

class _TransactionHeaderCard extends StatelessWidget {
  const _TransactionHeaderCard({required this.history});

  final ServiceHistory history;

  @override
  Widget build(BuildContext context) {
    final statusLabel = history.status.label;
    final payLabel = paymentStatusLabel(history.statusPembayaran);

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
                  history.kodeTransaksi,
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
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusChip(
                label: statusLabel,
                color: statusColor(statusLabel),
                icon: _successIcon(statusLabel),
                dense: true,
              ),
              if (history.statusPembayaran.isNotEmpty)
                StatusChip(
                  label: payLabel,
                  color: paymentStatusColor(history.statusPembayaran),
                  icon: _successIcon(payLabel),
                  dense: true,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransactionInfoCard extends StatelessWidget {
  const _TransactionInfoCard({required this.history});

  final ServiceHistory history;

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
                '${Formatters.dateFull(history.tanggal)} • ${Formatters.time(history.tanggal)}',
          ),
          _InfoIconRow(
            icon: Icons.store_mall_directory_outlined,
            label: 'Tenant',
            value: history.tenantNama,
          ),
          if (history.namaCabang.isNotEmpty)
            _InfoIconRow(
              icon: Icons.location_on_outlined,
              label: 'Cabang',
              value: history.namaCabang,
            ),
          _InfoIconRow(
            icon: Icons.two_wheeler_outlined,
            label: 'Kendaraan',
            value: '${history.vehicle.label} (${history.vehicle.platNomor})',
          ),
          _InfoIconRow(
            icon: Icons.speed_outlined,
            label: 'KM Kendaraan',
            value: Formatters.km(history.kmServis),
          ),
          if (history.namaKasir.isNotEmpty)
            _InfoIconRow(
              icon: Icons.person_outline,
              label: 'Kasir',
              value: history.namaKasir,
            ),
          if (history.keluhan.isNotEmpty)
            _InfoIconRow(
              icon: Icons.report_problem_outlined,
              label: 'Keluhan',
              value: history.keluhan,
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
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JasaLineCard extends StatelessWidget {
  const _JasaLineCard({required this.item});

  final ServiceItem item;

  @override
  Widget build(BuildContext context) {
    return _LineItemCard(
      accentColor: AppColors.primary,
      icon: Icons.build_circle_outlined,
      iconBg: AppColors.primary.withValues(alpha: 0.12),
      iconColor: AppColors.primary,
      category: 'Jasa',
      name: item.nama,
      subLines: [
        if (item.mekanik != null) 'Mekanik: ${item.mekanik}',
      ],
      price: item.subtotal,
    );
  }
}

class _SparepartLineCard extends StatelessWidget {
  const _SparepartLineCard({required this.item});

  final ServiceItem item;

  String get _qtyLabel {
    final qty =
        item.satuan != null ? '${item.qty} ${item.satuan}' : '${item.qty}';
    return '$qty x ${Formatters.rupiah(item.harga)}';
  }

  @override
  Widget build(BuildContext context) {
    return _LineItemCard(
      accentColor: AppColors.info,
      icon: Icons.inventory_2_outlined,
      iconBg: AppColors.royalBlue.withValues(alpha: 0.1),
      iconColor: AppColors.royalBlue,
      category: 'Sparepart',
      name: item.nama,
      subLines: [
        if (item.kodeBarang != null) item.kodeBarang!,
        if (item.qty > 0 || item.satuan != null) _qtyLabel,
      ],
      price: item.subtotal,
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

class _CostSummaryCard extends StatelessWidget {
  const _CostSummaryCard({required this.history});

  final ServiceHistory history;

  int get _pajakPct {
    final base = history.subtotalLayanan +
        history.subtotalBarang -
        history.diskon -
        history.nominalPromo;
    if (base <= 0 || history.pajak <= 0) return 0;
    return (history.pajak / base * 100).round();
  }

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
          if (history.subtotalLayanan > 0)
            _AmountRow('Subtotal Jasa', history.subtotalLayanan),
          if (history.subtotalBarang > 0)
            _AmountRow('Subtotal Barang', history.subtotalBarang),
          if (history.diskon > 0)
            _AmountRow(
              'Diskon${history.diskonPersen > 0 ? ' (${Formatters.number(history.diskonPersen)}%)' : ''}',
              -history.diskon,
            ),
          if (history.nominalPromo > 0)
            _AmountRow(
              'Promo${history.promoNama.isNotEmpty ? ' (${history.promoNama})' : ''}',
              -history.nominalPromo,
            ),
          if (history.pajak > 0)
            _AmountRow(
              _pajakPct > 0 ? 'Pajak ($_pajakPct%)' : 'Pajak',
              history.pajak,
            ),
          if (history.feePlatform > 0)
            _AmountRow('Fee Platform', history.feePlatform),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Biaya',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                Formatters.rupiah(history.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (history.metodeBayar.isNotEmpty ||
              history.nominalDiterima > 0) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            if (history.metodeBayar.isNotEmpty)
              _AmountRowText('Metode Bayar', history.metodeBayar),
            if (history.nominalDiterima > 0)
              _AmountRow('Dibayarkan', history.nominalDiterima),
            if (history.nominalDiterima > 0)
              _AmountRow('Kembalian', history.kembalian),
          ],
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

class _PhotoSection extends StatelessWidget {
  const _PhotoSection({required this.fotoUrls});

  final List<String> fotoUrls;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Foto Kendaraan',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: fotoUrls.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => Container(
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

class _FeedbackButton extends ConsumerWidget {
  const _FeedbackButton({required this.historyId});

  final String historyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(feedbackDetailProvider(historyId));
    final hasFeedback = async.value != null;
    return GradientButton(
      label: hasFeedback ? 'Lihat Feedback' : 'Beri Feedback',
      icon: hasFeedback ? Icons.visibility_outlined : Icons.rate_review_outlined,
      onPressed: () => context.push(
        hasFeedback ? Routes.feedbackDetail : Routes.feedbackCreate,
        extra: historyId,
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
