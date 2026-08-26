import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/fcm_service.dart';
import '../../core/theme/app_colors.dart';

/// Scaffold with a modern floating bottom navigation for the 5 main tabs.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  DateTime? _lastBackPress;

  static const _exitWindow = Duration(seconds: 2);

  /// Pindah tab TIDAK lagi me-refetch data — tiap tab fetch sekali saat pertama
  /// dibuka lalu memakai cache. Data hanya di-hit ulang lewat refresh manual
  /// (pull-to-refresh / tombol "Coba Lagi") atau saat ganti tenant.
  void _onTap(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  void _handleBack() {
    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > _exitWindow) {
      _lastBackPress = now;
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text('Tekan lagi untuk keluar'),
          duration: _exitWindow,
        ),
      );
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        extendBody: true,
        body: widget.navigationShell,
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 70),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.deepNavy.withValues(alpha: 0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: IntrinsicHeight(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (final item in _items)
                    _NavButton(
                      item: item,
                      selected: widget.navigationShell.currentIndex ==
                          item.branchIndex,
                      onTap: () => _onTap(item.branchIndex),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _items = [
    (_NavItem(icon: Icons.home_rounded, label: 'Home', branchIndex: 0)),
    (_NavItem(icon: Icons.calendar_month_rounded, label: 'Booking', branchIndex: 1)),
    (_NavItem(icon: Icons.confirmation_num_rounded, label: 'Antrian', branchIndex: 2)),
    (_NavItem(icon: Icons.person_rounded, label: 'Akun', branchIndex: 4)),
  ];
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
              // Pil latar menandai tab aktif tanpa menggeser tata letak.
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Icon(item.icon, size: 22, color: color),
              ),
              const SizedBox(height: 3),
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
