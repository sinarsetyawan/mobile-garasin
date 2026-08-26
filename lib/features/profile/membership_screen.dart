import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/gradients.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class MembershipScreen extends ConsumerWidget {
  const MembershipScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final tenants = session.tenants;
    final active = session.activeTenant;

    return GradientScaffold(
      title: 'Membership Bengkel',
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: tenants.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, i) {
          final t = tenants[i];
          final isActive = active?.id == t.id;
          return _MembershipCard(
            tenant: t,
            isActive: isActive,
            onActivate: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await ref.read(sessionProvider.notifier).selectTenant(t);
                messenger.showSnackBar(
                  SnackBar(content: Text('Bengkel aktif: ${t.nama}')),
                );
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Gagal mengganti bengkel: $e')),
                );
              }
            },
          );
        },
      ),
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({
    required this.tenant,
    required this.isActive,
    required this.onActivate,
  });

  final Tenant tenant;
  final bool isActive;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      border: isActive
          ? Border.all(color: AppColors.primary, width: 1.6)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.store_mall_directory,
                    color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tenant.nama,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    if (tenant.cabang != null)
                      Text(tenant.cabang!,
                          style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              StatusChip(
                label: tenant.active ? 'Member Aktif' : 'Nonaktif',
                color: tenant.active ? AppColors.success : AppColors.textMuted,
                dense: true,
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              const Icon(Icons.event, size: 15, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text('Bergabung ${Formatters.date(tenant.joinedAt)}',
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: isActive
                ? OutlinedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.check_circle,
                        color: AppColors.primary),
                    label: const Text('Tenant Aktif Saat Ini'),
                  )
                : FilledButton(
                    onPressed: onActivate,
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary),
                    child: const Text('Jadikan Tenant Aktif'),
                  ),
          ),
        ],
      ),
    );
  }
}
