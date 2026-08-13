import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/contact_launcher.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import 'cabang_widgets.dart';

/// Informasi cabang, dengan dua tab: cabang milik tenant aktif ("Cabang
/// Saya", bisa dibuka ke detail jadwal/libur), dan seluruh cabang lintas
/// tenant diurutkan terdekat ("Semua Cabang", informasional saja — lihat
/// catatan di [_NearbyCabangCard]).
class CabangInfoScreen extends StatelessWidget {
  const CabangInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: GradientScaffold(
        title: 'Informasi Cabang',
        showBack: false,
        headerChild: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: TabBar(
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
            ),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            tabs: const [
              Tab(text: 'Cabang Saya'),
              Tab(text: 'Semua Cabang'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _MyTenantTab(),
            _NearbyTab(),
          ],
        ),
      ),
    );
  }
}

/// Daftar cabang dari tenant aktif pelanggan. Ketuk kartu untuk membuka
/// detail cabang (jadwal operasional & libur khusus).
class _MyTenantTab extends ConsumerWidget {
  const _MyTenantTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cabang = ref.watch(bengkelProvider);
    return cabang.when(
      loading: () => const SkeletonList(itemHeight: 132),
      error: (e, _) => ErrorRetry(
        error: e,
        onRetry: () => ref.invalidate(bengkelProvider),
      ),
      data: (list) {
        Future<void> onRefresh() async {
          ref.invalidate(bengkelProvider);
          await ref.read(bengkelProvider.future);
        }

        if (list.isEmpty) {
          return RefreshIndicator(
            onRefresh: onRefresh,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
                  children: [
                    ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: const EmptyState(
                        title: 'Belum Ada Cabang',
                        message: 'Cabang untuk tenant aktif belum tersedia.',
                        icon: Icons.store_mall_directory,
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView.separated(
            // Bawah dilebihkan agar kartu terakhir tidak tertutup bottom nav.
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) => _CabangCard(cabang: list[i]),
          ),
        );
      },
    );
  }
}

/// Semua cabang lintas tenant, diurutkan terdekat dari lokasi GPS device.
/// Kartu di sini murni informasional (tanpa navigasi ke detail) karena
/// jadwal operasional & libur khusus di backend hanya bisa diakses untuk
/// cabang milik tenant aktif pelanggan.
class _NearbyTab extends ConsumerWidget {
  const _NearbyTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearby = ref.watch(nearbyBengkelProvider);
    return nearby.when(
      loading: () => const SkeletonList(itemHeight: 132),
      error: (e, _) => ErrorRetry(
        error: e,
        onRetry: () => ref.read(nearbyBengkelProvider.notifier).refresh(),
      ),
      data: (list) {
        if (list.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => ref.read(nearbyBengkelProvider.notifier).refresh(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
                  children: [
                    ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: const EmptyState(
                        title: 'Belum Ada Cabang di Sekitar',
                        message:
                            'Belum ada cabang dengan lokasi terdaftar di sekitar Anda.',
                        icon: Icons.location_off_outlined,
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(nearbyBengkelProvider.notifier).refresh(),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) => _NearbyCabangCard(cabang: list[i]),
          ),
        );
      },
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

/// Kartu cabang lintas tenant: nama tenant pemilik + jarak, tanpa tombol
/// navigasi ke detail (lihat catatan di [_NearbyTab]). Tombol peta memakai
/// [ContactLauncher.openMaps], sama seperti di detail cabang.
class _NearbyCabangCard extends StatelessWidget {
  const _NearbyCabangCard({required this.cabang});
  final Bengkel cabang;

  @override
  Widget build(BuildContext context) {
    final telepon = cabang.telepon;
    final hasPhone = telepon != null && telepon.trim().isNotEmpty;
    final hasLokasi = cabang.latitude != null && cabang.longitude != null;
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
                    if (cabang.namaPerusahaan != null) ...[
                      const SizedBox(height: 2),
                      Text(cabang.namaPerusahaan!,
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600)),
                    ],
                  ],
                ),
              ),
              if (cabang.jarakMeter != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    Formatters.distance(cabang.jarakMeter!),
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          CabangInfoRow(
              icon: Icons.place_outlined,
              text: cabang.alamat.isEmpty ? '-' : cabang.alamat),
          if (hasPhone) ...[
            const SizedBox(height: 6),
            CabangInfoRow(icon: Icons.phone_outlined, text: telepon),
          ],
          if (hasPhone) ...[
            const SizedBox(height: 14),
            CabangContactButtons(telepon: telepon),
          ],
          if (hasLokasi) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    ContactLauncher.openMaps(cabang.latitude!, cabang.longitude!),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Lihat di Peta'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
