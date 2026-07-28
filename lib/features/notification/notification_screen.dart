import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  bool _onScrollNotification(ScrollNotification n) {
    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 300) {
      ref.read(notificationListProvider.notifier).loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final notifs = ref.watch(notificationListProvider);
    return GradientScaffold(
      title: 'Notifikasi',
      body: notifs.when(
        loading: () => const SkeletonList(itemHeight: 88),
        error: (e, _) => ErrorRetry(
          error: e,
          onRetry: () => ref.invalidate(notificationListProvider),
        ),
        data: (data) {
          if (data.items.isEmpty) {
            return const EmptyState(
              title: 'Belum Ada Notifikasi',
              icon: Icons.notifications_none,
            );
          }
          return RefreshIndicator(
            onRefresh: () =>
                ref.read(notificationListProvider.notifier).refresh(),
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScrollNotification,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: data.items.length + (data.hasMore ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  if (i >= data.items.length) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                          child: SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2))),
                    );
                  }
                  final item = data.items[i];
                  return _NotifCard(
                    item: item,
                    onTap: item.read
                        ? null
                        : () => ref
                            .read(notificationListProvider.notifier)
                            .markRead(item.id),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotifCard extends StatelessWidget {
  const _NotifCard({required this.item, this.onTap});
  final NotificationItem item;
  final VoidCallback? onTap;

  static const _meta = {
    NotifCategory.antrian: (Icons.confirmation_number, AppColors.primary),
    NotifCategory.booking: (Icons.event_available, AppColors.primary),
    NotifCategory.service: (Icons.build_circle, AppColors.info),
    NotifCategory.reminder: (Icons.notifications_active, AppColors.warning),
    NotifCategory.promo: (Icons.local_offer, AppColors.secondary),
    NotifCategory.pembayaran: (Icons.payments, AppColors.success),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _meta[item.category]!;
    return GlassCard(
      onTap: onTap,
      color: item.read ? AppColors.surface : AppColors.primary.withValues(alpha: 0.04),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(item.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                    if (!item.read)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(item.body,
                    style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.4)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(item.category.label,
                          style: TextStyle(
                              color: color,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600)),
                    ),
                    const Spacer(),
                    Text(Formatters.dateTime(item.time),
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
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
