import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/gradients.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

/// Shown after login when the customer is a member of more than one bengkel.
/// Also reusable from Profile as a tenant switcher (pop on select).
class TenantSelectionScreen extends ConsumerWidget {
  const TenantSelectionScreen({super.key, this.asSwitcher = false});

  final bool asSwitcher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final tenants = session.tenants;
    final active = session.activeTenant;

    Future<void> choose(Tenant t) async {
      try {
        await ref.read(sessionProvider.notifier).selectTenant(t);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal mengganti bengkel: $e')),
          );
        }
        return;
      }
      if (!context.mounted) return;
      if (asSwitcher) {
        context.pop();
      } else {
        context.go(Routes.home);
      }
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (asSwitcher)
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                    ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pilih Bengkel Aktif',
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Anda terdaftar di beberapa bengkel. Pilih bengkel yang ingin digunakan.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(24),
                itemCount: tenants.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, i) {
                  final t = tenants[i];
                  final isActive = active?.id == t.id;
                  return _TenantCard(
                    tenant: t,
                    active: isActive,
                    onTap: () => choose(t),
                  );
                },
              ),
            ),
            if (!asSwitcher)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: TextButton(
                  onPressed: tenants.isEmpty ? null : () => choose(tenants.first),
                  child: const Text('Ganti Bengkel Nanti'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  const _TenantCard({
    required this.tenant,
    required this.active,
    required this.onTap,
  });

  final Tenant tenant;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      border: active
          ? Border.all(color: AppColors.primary, width: 1.6)
          : null,
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.store_mall_directory,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tenant.nama,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  tenant.alamat,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            active ? Icons.check_circle : Icons.chevron_right,
            color: active ? AppColors.primary : AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
