import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

/// Daftar promo aktif untuk tenant aktif. Bisa difilter per cabang; promo yang
/// berlaku untuk semua cabang selalu ikut tampil.
class PromoListScreen extends ConsumerStatefulWidget {
  const PromoListScreen({super.key});

  @override
  ConsumerState<PromoListScreen> createState() => _PromoListScreenState();
}

class _PromoListScreenState extends ConsumerState<PromoListScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      ref.read(promoListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(promoListProvider);
    final cabang = ref.watch(bengkelProvider);
    final selectedCabang = state.value?.cabangId;

    return GradientScaffold(
      title: 'Promo',
      body: Column(
        children: [
          _CabangFilterBar(
            cabang: cabang.value ?? const [],
            selectedId: selectedCabang,
            onSelect: (id) => ref.read(promoListProvider.notifier).setCabang(id),
          ),
          Expanded(
            child: state.when(
              loading: () => const SkeletonList(itemHeight: 150),
              error: (e, _) => ErrorRetry(
                error: e,
                onRetry: () => ref.invalidate(promoListProvider),
              ),
              data: (data) {
                if (data.items.isEmpty) {
                  return const EmptyState(
                    title: 'Belum Ada Promo',
                    message: 'Promo aktif untuk pilihan ini belum tersedia.',
                    icon: Icons.local_offer_outlined,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(promoListProvider.notifier).refresh(),
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: data.items.length + (data.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) {
                      if (i >= data.items.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      return _PromoCard(promo: data.items[i]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CabangFilterBar extends StatelessWidget {
  const _CabangFilterBar({
    required this.cabang,
    required this.selectedId,
    required this.onSelect,
  });
  final List<Bengkel> cabang;
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    if (cabang.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        children: [
          _Chip(
            label: 'Semua Cabang',
            selected: selectedId == null,
            onTap: () => onSelect(null),
          ),
          for (final c in cabang)
            _Chip(
              label: c.namaCabang,
              selected: selectedId == c.id,
              onTap: () => onSelect(c.id),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.textSecondary,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
        backgroundColor: AppColors.surface,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.promo});
  final Promo promo;

  @override
  Widget build(BuildContext context) {
    final benefit = promo.benefitSummary;
    return GlassCard(
      border: Border.all(color: AppColors.border),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.local_offer, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(promo.nama,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    if (benefit != null) ...[
                      const SizedBox(height: 3),
                      Text(benefit,
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                    ],
                  ],
                ),
              ),
              if (promo.kode.isNotEmpty)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(promo.kode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                  ),
                ),
            ],
          ),
          if (promo.deskripsi.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(promo.deskripsi,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12.5)),
          ],
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.store_mall_directory_outlined,
            text: promo.cabangLabel,
          ),
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.event_outlined,
            text:
                '${Formatters.date(promo.mulai)} – ${Formatters.date(promo.selesai)}',
          ),
          if (promo.kuota != null) ...[
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.confirmation_number_outlined,
              text: 'Sisa kuota: ${promo.kuota! - promo.kuotaTerpakai}'
                  ' dari ${promo.kuota}',
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12.5)),
        ),
      ],
    );
  }
}
