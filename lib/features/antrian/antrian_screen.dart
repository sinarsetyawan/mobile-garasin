import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_header.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

/// Seberapa jauh antrian berjalan, 0..1.
///
/// Model [Antrian] tidak menyimpan waktu mulai maupun posisi awal, jadi
/// persentase sejati tak bisa dihitung. Nilainya diturunkan dari tahap alur
/// [kAntrianFlow] supaya konsisten dengan timeline di bawah hero card.
double antrianProgress(AntrianStatus status) {
  final i = kAntrianFlow.indexOf(status);
  if (i < 0) return 0; // skipped / cancel — alur berhenti
  return (i + 1) / kAntrianFlow.length;
}

class AntrianScreen extends ConsumerWidget {
  const AntrianScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final antrian = ref.watch(antrianProvider);
    final data = antrian.asData?.value;

    return GradientScaffold(
      title: 'Antrian Anda',
      subtitle: data?.tenantNama,
      showBack: false,
      actions: [
        HeaderIconButton(
          icon: Icons.history_rounded,
          tooltip: 'Riwayat Antrian',
          onTap: () => context.push(Routes.antrianHistory),
        ),
      ],
      headerChild: data == null ? null : _HeroCard(antrian: data),
      body: antrian.when(
        loading: () => const SkeletonList(itemCount: 3, itemHeight: 84),
        error: (e, _) => ErrorRetry(
          error: e,
          onRetry: () => ref.invalidate(antrianProvider),
        ),
        data: (a) {
          Future<void> onRefresh() async {
            ref.invalidate(antrianProvider);
            await ref.read(antrianProvider.future);
          }

          if (a == null) {
            return RefreshIndicator(
              onRefresh: onRefresh,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 110),
                    children: [
                      ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight),
                        child: const EmptyState(
                          title: 'Belum Ada Antrian',
                          message:
                              'Antrian aktif akan muncul saat Anda check-in di bengkel.',
                          icon: Icons.confirmation_num_outlined,
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 110),
              children: [
                Text(
                  a.status.isTerminal ? 'Status Antrian' : 'Progress Pengerjaan',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                if (a.status.isTerminal)
                  _StatusResultCard.forStatus(a.status)
                else ...[
                  _ProgressTimeline(currentStatus: a.status),
                  if (a.status == AntrianStatus.done) ...[
                    const SizedBox(height: 14),
                    _StatusResultCard.forStatus(a.status),
                  ],
                ],
                if (a.status == AntrianStatus.waiting) ...[
                  const SizedBox(height: 16),
                  const _LeaveLocationNote(),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Kartu hero di area gradient: nomor antrian, sisa antrean, progress, ETA.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.antrian});
  final Antrian antrian;

  @override
  Widget build(BuildContext context) {
    final progress = antrianProgress(antrian.status);
    final white70 = Colors.white.withValues(alpha: 0.72);

    return GlassCard(
      glass: true,
      borderRadius: 22,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NOMOR',
                      style: TextStyle(
                        color: white70,
                        fontSize: 11,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      antrian.nomorAntrian,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'SISA',
                    style: TextStyle(
                      color: white70,
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${antrian.posisi} orang',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.secondary),
            ),
          ),
          const SizedBox(height: 12),
          if (antrian.status != AntrianStatus.calling) ...[
            for (final line in _estimationLines(antrian)) ...[
              Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 15, color: white70),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      line,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ],
          if (antrian.status == AntrianStatus.calling &&
              antrian.nomorLoket != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.secondary.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.meeting_room_outlined,
                      color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Silakan ke Loket ${antrian.nomorLoket}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

List<String> _estimationLines(Antrian antrian) {
  switch (antrian.status) {
    case AntrianStatus.onProgress:
      if (antrian.perkiraanSelesai != null) {
        return [
          'Perkiraan selesai sekitar ${Formatters.time(antrian.perkiraanSelesai!)}',
        ];
      }
      if ((antrian.estimasiMenit) > 0) {
        return [
          'Perkiraan selesai sekitar ${Formatters.durasi(antrian.estimasiMenit)} lagi',
        ];
      }
      return const [];
    case AntrianStatus.waiting:
      final lines = <String>[];
      if (antrian.perkiraanDipanggil != null) {
        lines.add(
          'Perkiraan dipanggil sekitar ${Formatters.time(antrian.perkiraanDipanggil!)}',
        );
      } else if (antrian.estimasiMenit > 0) {
        lines.add('Perkiraan dipanggil ${antrian.estimasiMenit} menit lagi');
      }
      if (antrian.disarankanDatang != null) {
        lines.add(
          'Disarankan datang ${Formatters.time(antrian.disarankanDatang!)}',
        );
      }
      return lines;
    default:
      if (antrian.estimasiMenit > 0) {
        return ['Perkiraan dipanggil ${antrian.estimasiMenit} menit lagi'];
      }
      return const [];
  }
}

/// Timeline tahap antrian sebagai daftar kartu.
class _ProgressTimeline extends StatelessWidget {
  const _ProgressTimeline({required this.currentStatus});
  final AntrianStatus currentStatus;

  @override
  Widget build(BuildContext context) {
    final currentIndex = kAntrianFlow.indexOf(currentStatus);
    return Column(
      children: [
        for (var i = 0; i < kAntrianFlow.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _StageCard(
            label: kAntrianFlow[i].label,
            done: i < currentIndex,
            active: i == currentIndex,
          ),
        ],
      ],
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    required this.label,
    required this.done,
    required this.active,
  });

  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final (color, icon, trailing) = switch ((done, active)) {
      (true, _) => (AppColors.success, Icons.check_circle_outline, 'selesai'),
      (_, true) => (AppColors.warning, Icons.schedule_rounded, 'sekarang'),
      _ => (AppColors.textMuted, Icons.circle_outlined, 'menunggu'),
    };
    final reached = done || active;

    return GlassCard(
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: active
          ? Border.all(color: AppColors.warning.withValues(alpha: 0.35))
          : null,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: reached
                  ? color.withValues(alpha: 0.12)
                  : AppColors.surfaceMuted,
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color:
                    reached ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
          Flexible(
            child: Text(
              trailing,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style:
                  const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu hasil akhir — dipakai untuk status selesai, dilewati, dan dibatalkan.
class _StatusResultCard extends StatelessWidget {
  const _StatusResultCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.description,
  });

  factory _StatusResultCard.forStatus(AntrianStatus status) =>
      switch (status) {
        AntrianStatus.cancel => _StatusResultCard(
            color: AppColors.danger,
            icon: Icons.cancel_outlined,
            title: status.label,
            description: 'Antrian Anda dibatalkan.',
          ),
        AntrianStatus.skipped => _StatusResultCard(
            color: AppColors.warning,
            icon: Icons.skip_next_outlined,
            title: status.label,
            description: 'Antrian Anda dilewati. Silakan hubungi petugas.',
          ),
        _ => _StatusResultCard(
            color: AppColors.success,
            icon: Icons.check_circle_outline,
            title: AntrianStatus.done.label,
            description: 'Servis Anda telah selesai. Terima kasih.',
          ),
      };

  final Color color;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaveLocationNote extends StatelessWidget {
  const _LeaveLocationNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.deepNavy.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.place_outlined,
              size: 20, color: AppColors.deepNavy),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Anda bisa tinggalkan lokasi. Kami kabari saat giliran hampir tiba.',
              style: TextStyle(
                color: AppColors.deepNavy,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
