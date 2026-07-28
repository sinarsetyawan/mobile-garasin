import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import 'cabang_widgets.dart';

/// Menampilkan daftar cabang dari tenant aktif beserta tombol kontak
/// (WhatsApp & telepon). Ketuk kartu untuk membuka detail cabang.
class CabangInfoScreen extends ConsumerWidget {
  const CabangInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cabang = ref.watch(bengkelProvider);
    return GradientScaffold(
      title: 'Informasi Cabang',
      showBack: false,
      body: cabang.when(
        loading: () => const SkeletonList(itemHeight: 132),
        error: (e, _) => ErrorRetry(
          error: e,
          onRetry: () => ref.invalidate(bengkelProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              title: 'Belum Ada Cabang',
              message: 'Cabang untuk tenant aktif belum tersedia.',
              icon: Icons.store_mall_directory,
            );
          }
          return ListView.separated(
            // Bawah dilebihkan agar kartu terakhir tidak tertutup bottom nav.
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) => _CabangCard(cabang: list[i]),
          );
        },
      ),
    );
  }
}

class _CabangCard extends StatelessWidget {
  const _CabangCard({required this.cabang});
  final Bengkel cabang;

  @override
  Widget build(BuildContext context) {
    final telepon = cabang.telepon;
    final hasPhone = telepon != null && telepon.trim().isNotEmpty;
    return GlassCard(
      border: Border.all(color: AppColors.border),
      onTap: () => context.push(Routes.detailCabang, extra: cabang),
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
                child: const Icon(Icons.store_mall_directory,
                    color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cabang.namaCabang,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15)),
                    if (cabang.kodeCabang.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text('Kode: ${cabang.kodeCabang}',
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 11.5)),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 12),
          CabangInfoRow(
              icon: Icons.place_outlined,
              text: cabang.alamat.isEmpty ? '-' : cabang.alamat),
          if (hasPhone) ...[
            const SizedBox(height: 6),
            CabangInfoRow(icon: Icons.phone_outlined, text: telepon),
            const SizedBox(height: 14),
            CabangContactButtons(telepon: telepon),
          ],
        ],
      ),
    );
  }
}
