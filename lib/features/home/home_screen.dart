import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/gradients.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_header.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import '../tenant/tenant_selection_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final promos = ref.watch(promosProvider);

    final unread = ref.watch(unreadCountProvider).maybeWhen(
          data: (count) => count,
          orElse: () => 0,
        );

    // Promo hanya menempati ruang saat sedang dimuat atau ada isinya; jika tenant
    // tidak punya promo, area banner dikosongkan agar Menu Cepat naik mengisi.
    final promoItems = promos.asData?.value ?? const <Promo>[];
    final hasPromos = promoItems.isNotEmpty;
    final showPromo = promos.isLoading || hasPromos;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(promosProvider);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            _Header(
              name: session.customer?.nama ?? 'Pelanggan',
              tenant: session.activeTenant,
              unread: unread,
              onNotifications: () {
                ref.invalidate(unreadCountProvider);
                ref.invalidate(notificationListProvider);
                context.push(Routes.notifications);
              },
            ),
            if (showPromo) ...[
              const SizedBox(height: 16),
              _PromoBanner(promos: promos),
              if (hasPromos) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextButton(
                      onPressed: () => context.push(Routes.promoList),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Lihat Semua Promo',
                          style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.build_rounded,
                        size: 16, color: AppColors.primary),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(child: SectionHeader(title: 'Menu Cepat')),
                ],
              ),
            ),
            const _QuickMenu(),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.tenant,
    required this.unread,
    required this.onNotifications,
  });

  final String name;
  final Tenant? tenant;
  final int unread;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return GradientHeader(
      subtitle: 'Halo, 👋',
      title: name,
      bottomRadius: 28,
      leading: const CircleAvatar(
        radius: 22,
        backgroundColor: Colors.white24,
        child: Icon(Icons.person, color: Colors.white),
      ),
      actions: [
        HeaderIconButton(
          icon: Icons.notifications_outlined,
          tooltip: 'Notifikasi',
          badgeCount: unread,
          onTap: onNotifications,
        ),
      ],
      child: GlassCard(
        glass: true,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const TenantSelectionScreen(asSwitcher: true),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.garage_rounded,
                  color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bengkel Aktif',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 11),
                  ),
                  Text(
                    tenant?.nama ?? 'Pilih bengkel',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Row(
              children: [
                Text('Ganti',
                    style: TextStyle(color: Colors.white, fontSize: 12.5)),
                Icon(Icons.swap_horiz, color: Colors.white, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.promos});
  final AsyncValue<List<Promo>> promos;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 104,
      child: promos.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: SkeletonShimmer(child: Skeleton(height: 104, radius: 18)),
        ),
        error: (_, _) => const SizedBox.shrink(),
        data: (all) {
          // Carousel maksimal 6 promo; selebihnya lewat "Lihat Semua Promo".
          final list = all.length > 6 ? all.sublist(0, 6) : all;
          return PageView.builder(
            controller: PageController(viewportFraction: 0.82),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final p = list[i];
              final gradient =
                  i.isEven ? AppGradients.primary : AppGradients.secondary;
              final onColor = i.isEven ? Colors.white : AppColors.black;
              return GestureDetector(
                onTap: () => context.push(Routes.promoList),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: onColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              p.deskripsi,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: onColor.withValues(alpha: 0.85),
                                  fontSize: 11),
                            ),
                            if (p.kode.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: onColor.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  'Kode: ${p.kode}',
                                  style: TextStyle(
                                      color: onColor,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Icon(Icons.local_offer,
                          color: onColor.withValues(alpha: 0.4), size: 40),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _QuickMenu extends ConsumerWidget {
  const _QuickMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = <(IconData, String, String, Color)>[
      (Icons.car_repair_rounded, 'Booking\nService', Routes.bookingCreate,
          AppColors.primary),
      (Icons.confirmation_num_rounded, 'Antrian\nSaya', Routes.antrian,
          AppColors.secondaryLight),
      (Icons.build_circle_rounded, 'Riwayat\nService', Routes.historyService,
          AppColors.deepTeal),
      (Icons.receipt_long_rounded, 'Riwayat\nPembelian',
          Routes.historyPenjualan, AppColors.success),
      (Icons.notifications_active_rounded, 'Reminder\nKendaraan',
          Routes.reminder, AppColors.warning),
      (Icons.garage_rounded, 'Informasi\nCabang', Routes.cabangInfo,
          AppColors.royalBlue),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.08,
        children: [
          for (final (icon, label, route, color) in items)
            GlassCard(
              padding: const EdgeInsets.all(8),
              onTap: () {
                if (route == Routes.bookingCreate ||
                    route == Routes.historyService ||
                    route == Routes.historyPenjualan ||
                    route == Routes.reminder ||
                    route == Routes.notifications) {
                  context.push(route);
                } else {
                  context.go(route);
                }
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w500, height: 1.2),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
