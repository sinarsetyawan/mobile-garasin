import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class ReminderScreen extends ConsumerWidget {
  const ReminderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(remindersProvider);
    return GradientScaffold(
      title: 'Reminder Kendaraan',
      body: reminders.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorRetry(
          error: e,
          onRetry: () => ref.invalidate(remindersProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(remindersProvider),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: const [
                  EmptyState(
                    title: 'Belum Ada Reminder',
                    message:
                        'Pengingat servis kendaraan Anda akan muncul di sini.',
                    icon: Icons.notifications_active_outlined,
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(remindersProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) => _ReminderCard(reminder: list[i]),
            ),
          );
        },
      ),
    );
  }
}

class _ReminderCard extends ConsumerStatefulWidget {
  const _ReminderCard({required this.reminder});
  final Reminder reminder;

  @override
  ConsumerState<_ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends ConsumerState<_ReminderCard> {
  bool _busy = false;

  Future<void> _act(Future<void> Function(String id) action, String okMsg) async {
    setState(() => _busy = true);
    try {
      await action(widget.reminder.id);
      ref.invalidate(remindersProvider);
      if (!mounted) return;
      _snack(okMsg, AppColors.success);
    } catch (e) {
      if (!mounted) return;
      _snack('$e', AppColors.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmAct({
    required String title,
    required String message,
    required String confirmLabel,
    required Future<void> Function(String id) action,
    required String okMsg,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );

    if (confirmed == true) await _act(action, okMsg);
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reminder = widget.reminder;
    final repo = ref.read(reminderRepositoryProvider);
    final color = statusColor(reminder.severity.label);
    final icon = switch (reminder.severity) {
      ReminderStatus.aman => Icons.check_circle,
      ReminderStatus.segera => Icons.warning_amber_rounded,
      ReminderStatus.terlambat => Icons.error,
    };
    final sisaKm = reminder.sisaKm;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.build_circle_outlined, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(reminder.namaBarang,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    Text('${reminder.vehicle.label} • ${reminder.vehicle.platNomor}',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              StatusChip(label: reminder.severity.label, color: color, icon: icon),
            ],
          ),
          const Divider(height: 22),
          if (reminder.kodeBarang != null && reminder.kodeBarang!.isNotEmpty) ...[
            _row(Icons.qr_code_2, 'Kode Barang', reminder.kodeBarang!),
            const SizedBox(height: 8),
          ],
          if (reminder.kmService != null)
            _row(Icons.speed, 'KM Service', Formatters.km(reminder.kmService!)),
          if (reminder.kmReminder != null) ...[
            const SizedBox(height: 8),
            _row(Icons.flag_outlined, 'Target Ganti',
                Formatters.km(reminder.kmReminder!)),
          ],
          if (reminder.tanggalService != null) ...[
            const SizedBox(height: 8),
            _row(Icons.build_outlined, 'Tanggal Service',
                Formatters.date(reminder.tanggalService!)),
          ],
          if (reminder.tanggalReminder != null) ...[
            const SizedBox(height: 8),
            _row(Icons.event, 'Jadwal Berikutnya',
                Formatters.date(reminder.tanggalReminder!)),
          ],
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(_catatan(reminder, sisaKm),
                style: TextStyle(color: color, fontSize: 12.5)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _confirmAct(
                            title: 'Abaikan Reminder',
                            message:
                                'Apakah Anda yakin ingin mengabaikan reminder ini?',
                            confirmLabel: 'Abaikan',
                            action: repo.dismiss,
                            okMsg: 'Reminder diabaikan',
                          ),
                  icon: const Icon(Icons.notifications_off_outlined, size: 18),
                  label: const Text('Abaikan'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _confirmAct(
                            title: 'Tandai Sudah Diganti',
                            message:
                                'Apakah Anda yakin item ini sudah diganti/diselesaikan?',
                            confirmLabel: 'Ya, Sudah',
                            action: repo.markDone,
                            okMsg: 'Reminder ditandai selesai',
                          ),
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check, size: 18),
                  label: const Text('Sudah Diganti'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _catatan(Reminder r, int? sisaKm) {
    if (r.severity == ReminderStatus.terlambat) {
      if (sisaKm != null && sisaKm < 0) {
        return 'Terlambat ${Formatters.km(-sisaKm)} — segera lakukan penggantian.';
      }
      return 'Sudah jatuh tempo — segera lakukan penggantian.';
    }
    if (sisaKm != null) {
      return 'Penggantian berikutnya ${Formatters.km(sisaKm)} lagi.';
    }
    return 'Pengingat penggantian ${r.namaBarang}.';
  }

  Widget _row(IconData icon, String label, String value) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
        ],
      );
}
