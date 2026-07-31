import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/contact_launcher.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_header.dart';
import '../../features/tenant/tenant_selection_screen.dart';
import '../../providers/app_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final customer = session.customer;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          GradientHeader(
            title: customer?.nama ?? '-',
            bottomRadius: 28,
            showBack: false,
            leading: const CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white24,
              child: Icon(Icons.person, color: Colors.white, size: 34),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _contactLine(Icons.mail_outline, customer?.email ?? '-'),
                const SizedBox(height: 4),
                _contactLine(Icons.phone_outlined, customer?.noHp ?? '-'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (session.activeTenant != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GlassCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        const TenantSelectionScreen(asSwitcher: true),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.store_mall_directory,
                        color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Bengkel Aktif',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                          Text(session.activeTenant!.nama,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const Text('Ganti',
                        style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600)),
                    const Icon(Icons.chevron_right,
                        color: AppColors.primary),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          _menuGroup(context, 'Akun', [
            _MenuItem(Icons.badge_outlined, 'Profil Saya',
                () => context.push(Routes.profileDetail)),
            _MenuItem(Icons.directions_car_filled, 'Kendaraan Saya',
                () => context.push(Routes.myVehicles)),
            _MenuItem(Icons.card_membership, 'Membership Bengkel',
                () => context.push(Routes.membership)),
          ]),
          const SizedBox(height: 16),
          _menuGroup(context, 'Pengaturan', [
            _MenuItem(Icons.notifications_outlined, 'Pengaturan Notifikasi',
                () => context.push(Routes.settings)),
            _MenuItem(Icons.lock_outline, 'Keamanan',
                () => context.push(Routes.settings)),
            _MenuItem(Icons.password, 'Ubah Password',
                () => context.push(Routes.changePassword)),
            _MenuItem(Icons.privacy_tip_outlined, 'Kebijakan Privasi',
                () => ContactLauncher.openPrivacyPolicy()),
          ]),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () => _confirmLogout(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(sessionProvider.notifier).logout();
      if (context.mounted) context.go(Routes.login);
    }
  }

  Widget _contactLine(IconData icon, String value) => Row(
        children: [
          Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.75)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
              ),
            ),
          ),
        ],
      );

  Widget _menuGroup(
      BuildContext context, String title, List<_MenuItem> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.textSecondary)),
          ),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  ListTile(
                    onTap: items[i].onTap,
                    leading: Icon(items[i].icon, color: AppColors.primary),
                    title: Text(items[i].label,
                        style: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w500)),
                    trailing: const Icon(Icons.chevron_right,
                        color: AppColors.textMuted),
                  ),
                  if (i != items.length - 1)
                    const Divider(height: 1, indent: 56),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem {
  _MenuItem(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}
