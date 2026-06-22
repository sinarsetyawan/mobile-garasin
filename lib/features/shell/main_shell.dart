import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/app_providers.dart';

/// Scaffold with a modern floating bottom navigation for the 5 main tabs.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _items = [
    (_NavItem(icon: Icons.home_rounded, label: 'Home', branchIndex: 0)),
    (_NavItem(icon: Icons.calendar_month_rounded, label: 'Booking', branchIndex: 1)),
    (_NavItem(icon: Icons.confirmation_num_rounded, label: 'Antrian', branchIndex: 2)),
    (_NavItem(icon: Icons.person_rounded, label: 'Profil', branchIndex: 4)),
  ];

  /// Refetch the tapped tab's data so a kept-alive (indexedStack) branch still
  /// consumes the API fresh on each tap.
  void _invalidateForTab(WidgetRef ref, int index) {
    switch (index) {
      case 0: // Home
        ref.invalidate(vehiclesProvider);
        ref.invalidate(promosProvider);
        ref.invalidate(notificationsProvider);
      case 1: // Booking
        ref.invalidate(bookingListProvider(BookingGroup.aktif));
        ref.invalidate(bookingListProvider(BookingGroup.riwayat));
      case 2: // Antrian
        ref.invalidate(antrianProvider);
      case 3: // Informasi Cabang
        ref.invalidate(bengkelProvider);
      // case 4 (Profil): no API-backed data to refetch.
    }
  }

  void _onTap(WidgetRef ref, int index) {
    _invalidateForTab(ref, index);
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final item in _items)
                _NavButton(
                  item: item,
                  selected: navigationShell.currentIndex == item.branchIndex,
                  onTap: () => _onTap(ref, item.branchIndex),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.branchIndex,
  });
  final IconData icon;
  final String label;

  /// Index of the matching [StatefulShellBranch] in the router. Kept explicit
  /// because the bottom nav shows fewer items than there are branches (the
  /// Chat branch has no tab but is still reachable from Home).
  final int branchIndex;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textMuted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.icon, size: 24, color: color),
              const SizedBox(height: 4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
