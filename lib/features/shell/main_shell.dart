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
    (_NavItem(icon: Icons.home_rounded, label: 'Home')),
    (_NavItem(icon: Icons.calendar_month_rounded, label: 'Booking')),
    (_NavItem(icon: Icons.confirmation_num_rounded, label: 'Antrian')),
    (_NavItem(icon: Icons.chat_bubble_rounded, label: 'Pesan')),
    (_NavItem(icon: Icons.person_rounded, label: 'Profil')),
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
      case 3: // Pesan / Chat
        ref.invalidate(chatThreadsProvider);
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
              for (var i = 0; i < _items.length; i++)
                _NavButton(
                  item: _items[i],
                  selected: navigationShell.currentIndex == i,
                  onTap: () => _onTap(ref, i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({required this.icon, required this.label});
  final IconData icon;
  final String label;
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
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 0),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                item.icon,
                size: 24,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    item.label,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
