import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/gradients.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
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
    final vehicles = ref.watch(vehiclesProvider);
    final promos = ref.watch(promosProvider);
    final notifs = ref.watch(notificationsProvider);

    final unread = notifs.maybeWhen(
      data: (list) => list.where((n) => !n.read).length,
      orElse: () => 0,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(vehiclesProvider);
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
                ref.invalidate(notificationsProvider);
                context.push(Routes.notifications);
              },
            ),
            const SizedBox(height: 16),
            _PromoBanner(promos: promos),
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SectionHeader(title: 'Menu Cepat'),
            ),
            const SizedBox(height: 12),
            const _QuickMenu(),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SectionHeader(
                title: 'Kendaraan Saya',
                actionLabel: 'Lihat Semua',
                onAction: () {
                  ref.invalidate(vehiclesProvider);
                  context.push(Routes.myVehicles);
                },
              ),
            ),
            const SizedBox(height: 12),
            _VehicleList(vehicles: vehicles),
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
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
      decoration: const BoxDecoration(
        gradient: AppGradients.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white24,
                child: Icon(Icons.person, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, 👋',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13),
                    ),
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              _IconBadge(
                icon: Icons.notifications_outlined,
                count: unread,
                onTap: onNotifications,
              ),
            ],
          ),
          const SizedBox(height: 18),
          GlassCard(
            glass: true,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const TenantSelectionScreen(asSwitcher: true),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.store_mall_directory,
                    color: Colors.white, size: 20),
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
                        style: TextStyle(
                            color: Colors.white, fontSize: 12.5)),
                    Icon(Icons.swap_horiz, color: Colors.white, size: 18),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge(
      {required this.icon, required this.count, required this.onTap});
  final IconData icon;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          if (count > 0)
            Positioned(
              right: -2,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: const BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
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
      height: 130,
      child: promos.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: SkeletonShimmer(child: Skeleton(height: 130, radius: 20)),
        ),
        error: (_, _) => const SizedBox.shrink(),
        data: (list) => PageView.builder(
          controller: PageController(viewportFraction: 0.9),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final p = list[i];
            final gradient =
                i.isEven ? AppGradients.primary : AppGradients.secondary;
            final onColor = i.isEven ? Colors.white : AppColors.black;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(20),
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
                          style: TextStyle(
                            color: onColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          p.deskripsi,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: onColor.withValues(alpha: 0.85),
                              fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: onColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Kode: ${p.kode}',
                            style: TextStyle(
                                color: onColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.local_offer,
                      color: onColor.withValues(alpha: 0.4), size: 56),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _QuickMenu extends ConsumerWidget {
  const _QuickMenu();

  /// Refetch (invalidate) the destination screen's data when the matching menu
  /// icon is tapped, so it always consumes the API fresh.
  static final _refreshOnTap = <String, void Function(WidgetRef)>{
    Routes.bookingCreate: (ref) => ref.invalidate(bengkelProvider),
    Routes.antrian: (ref) => ref.invalidate(antrianProvider),
    Routes.historyService: (ref) => ref.invalidate(serviceHistoryProvider),
    Routes.historyPenjualan: (ref) => ref.invalidate(saleHistoryProvider),
    Routes.reminder: (ref) => ref.invalidate(remindersProvider),
    Routes.chatList: (ref) => ref.invalidate(chatThreadsProvider),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = <(IconData, String, String)>[
      (Icons.build_circle_outlined, 'Booking\nService', Routes.bookingCreate),
      (Icons.confirmation_num_outlined, 'Antrian\nSaya', Routes.antrian),
      (Icons.history, 'Riwayat\nService', Routes.historyService),
      (Icons.receipt_long_outlined, 'Riwayat\nPembelian', Routes.historyPenjualan),
      (Icons.notifications_active_outlined, 'Reminder\nKendaraan', Routes.reminder),
      (Icons.chat_outlined, 'Chat\nBengkel', Routes.chatList),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.95,
        children: [
          for (final (icon, label, route) in items)
            GlassCard(
              padding: const EdgeInsets.all(10),
              onTap: () {
                _refreshOnTap[route]?.call(ref);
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
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: AppColors.primary, size: 24),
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

class _VehicleList extends StatelessWidget {
  const _VehicleList({required this.vehicles});
  final AsyncValue<List<Vehicle>> vehicles;

  @override
  Widget build(BuildContext context) {
    return vehicles.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: SkeletonShimmer(child: Skeleton(height: 150, radius: 20)),
      ),
      error: (e, _) => const SizedBox.shrink(),
      data: (list) => SizedBox(
        height: 160,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          scrollDirection: Axis.horizontal,
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (_, i) => _VehicleCard(vehicle: list[i]),
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle});
  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  vehicle.platNomor,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.directions_car_filled,
                  color: Colors.white, size: 30),
            ],
          ),
          const Spacer(),
          Text(
            vehicle.label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _spec(Icons.calendar_today, '${vehicle.tahun}'),
              const SizedBox(width: 18),
              _spec(Icons.speed, Formatters.km(vehicle.kmTerakhir)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _spec(IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(text,
              style: const TextStyle(
                  fontSize: 12.5, color: AppColors.textSecondary)),
        ],
      );
}
