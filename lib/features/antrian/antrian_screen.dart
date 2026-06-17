import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/gradients.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

class AntrianScreen extends ConsumerWidget {
  const AntrianScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final antrian = ref.watch(antrianProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Antrian Saya'), toolbarHeight: 64),
      body: antrian.when(
        loading: () => const SkeletonList(itemCount: 3, itemHeight: 120),
        error: (e, _) => Center(child: Text('$e')),
        data: (a) {
          if (a == null) {
            return const EmptyState(
              title: 'Belum Ada Antrian',
              message: 'Antrian aktif akan muncul saat Anda check-in di bengkel.',
              icon: Icons.confirmation_num_outlined,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(antrianProvider),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                _TicketCard(antrian: a),
                const SizedBox(height: 20),
                const Text('Progress Pengerjaan',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                _ProgressStepper(currentStage: a.stage),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.antrian});
  final Antrian antrian;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppGradients.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Text('Nomor Antrian Anda',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9), fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            antrian.nomorAntrian,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 44,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          Text('${antrian.tenantNama} • ${antrian.vehicle.platNomor}',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9), fontSize: 13)),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _stat('Posisi', '${antrian.posisi} di depan'),
              ),
              Container(width: 1, height: 36, color: Colors.white30),
              Expanded(
                child: _stat('Estimasi', '± ${antrian.estimasiMenit} menit'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Column(
        children: [
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15)),
        ],
      );
}

class _ProgressStepper extends StatelessWidget {
  const _ProgressStepper({required this.currentStage});
  final AntrianStage currentStage;

  @override
  Widget build(BuildContext context) {
    final stages = AntrianStage.values;
    final currentIndex = stages.indexOf(currentStage);
    return GlassCard(
      child: Column(
        children: [
          for (var i = 0; i < stages.length; i++)
            _StageRow(
              label: stages[i].label,
              done: i < currentIndex,
              active: i == currentIndex,
              isLast: i == stages.length - 1,
            ),
        ],
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.label,
    required this.done,
    required this.active,
    required this.isLast,
  });

  final String label;
  final bool done;
  final bool active;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = done || active ? AppColors.primary : AppColors.border;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: done
                      ? AppColors.primary
                      : (active ? AppColors.primary : AppColors.surfaceMuted),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: done || active
                        ? AppColors.primary
                        : AppColors.border,
                    width: 2,
                  ),
                ),
                child: Icon(
                  done
                      ? Icons.check
                      : (active ? Icons.autorenew : Icons.circle),
                  size: done || active ? 16 : 8,
                  color:
                      done || active ? Colors.white : AppColors.textMuted,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: color),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Padding(
            padding: EdgeInsets.only(top: 4, bottom: isLast ? 0 : 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight:
                        active ? FontWeight.w700 : FontWeight.w500,
                    color: done || active
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
                if (active)
                  const Text('Sedang berlangsung',
                      style: TextStyle(
                          color: AppColors.primary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
