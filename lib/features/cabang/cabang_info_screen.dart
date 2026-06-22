import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/contact_launcher.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';

/// Menampilkan daftar cabang dari tenant aktif beserta tombol kontak
/// (WhatsApp & telepon). Menggantikan fitur chat sebelumnya.
class CabangInfoScreen extends ConsumerWidget {
  const CabangInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cabang = ref.watch(bengkelProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Informasi Cabang'), toolbarHeight: 64),
      body: cabang.when(
        loading: () => const SkeletonList(itemHeight: 132),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              title: 'Belum Ada Cabang',
              message: 'Cabang untuk tenant aktif belum tersedia.',
              icon: Icons.store_mall_directory,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) => _CabangCard(cabang: list[i]),
          );
        },
      ),
    );
  }
}

class _CabangCard extends StatelessWidget {
  const _CabangCard({required this.cabang});
  final Bengkel cabang;

  @override
  Widget build(BuildContext context) {
    final telepon = cabang.telepon;
    final hasPhone = telepon != null && telepon.trim().isNotEmpty;
    return GlassCard(
      border: Border.all(color: AppColors.border),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.store_mall_directory,
                    color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cabang.namaCabang,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15)),
                    if (cabang.kodeCabang.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text('Kode: ${cabang.kodeCabang}',
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 11.5)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _InfoRow(icon: Icons.place_outlined, text: cabang.alamat.isEmpty ? '-' : cabang.alamat),
          if (hasPhone) ...[
            const SizedBox(height: 6),
            _InfoRow(icon: Icons.phone_outlined, text: telepon),
          ],
          if (hasPhone) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    icon: Icons.chat,
                    label: 'WhatsApp',
                    color: AppColors.success,
                    onTap: () => ContactLauncher.openWhatsApp(telepon),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.call,
                    label: 'Telepon',
                    color: AppColors.primary,
                    onTap: () => ContactLauncher.openDial(telepon),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13, height: 1.35)),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w600, fontSize: 13.5)),
            ],
          ),
        ),
      ),
    );
  }
}
