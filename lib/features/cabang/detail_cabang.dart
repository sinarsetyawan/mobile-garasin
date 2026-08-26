import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/network/api_error.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/contact_launcher.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/models/models.dart';
import '../../providers/app_providers.dart';
import 'cabang_widgets.dart';

/// Detail satu cabang: info kontak, jadwal operasional harian, dan hari libur
/// khusus. Dibuka dari [CabangInfoScreen] dengan [Bengkel] sebagai extra.
class DetailCabangScreen extends ConsumerWidget {
  const DetailCabangScreen({super.key, required this.cabang});

  final Bengkel cabang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GradientScaffold(
      title: cabang.namaCabang,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _infoCard(),
          if (cabang.latitude != null && cabang.longitude != null) ...[
            const SizedBox(height: 16),
            _MapSection(cabang: cabang),
          ],
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Jadwal Operasional',
            icon: Icons.schedule,
            child: _JadwalSection(cabangId: cabang.id),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Hari Libur Khusus',
            icon: Icons.event_busy,
            child: _LiburSection(cabangId: cabang.id),
          ),
        ],
      ),
    );
  }

  Widget _infoCard() {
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
          CabangInfoRow(
              icon: Icons.place_outlined,
              text: cabang.alamat.isEmpty ? '-' : cabang.alamat),
          if (hasPhone) ...[
            const SizedBox(height: 6),
            CabangInfoRow(icon: Icons.phone_outlined, text: telepon),
            const SizedBox(height: 14),
            CabangContactButtons(telepon: telepon),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard(
      {required this.title, required this.icon, required this.child});
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      border: Border.all(color: AppColors.border),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14.5)),
            ],
          ),
          const Divider(height: 20),
          child,
        ],
      ),
    );
  }
}

/// Peta lokasi cabang (OpenStreetMap, non-interaktif). Tap untuk buka
/// Google Maps ke koordinat cabang.
class _MapSection extends StatelessWidget {
  const _MapSection({required this.cabang});
  final Bengkel cabang;

  @override
  Widget build(BuildContext context) {
    final lat = cabang.latitude!;
    final lng = cabang.longitude!;
    final point = LatLng(lat, lng);

    return GlassCard(
      border: Border.all(color: AppColors.border),
      borderRadius: 16,
      padding: EdgeInsets.zero,
      onTap: () => ContactLauncher.openMaps(lat, lng),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
            child: SizedBox(
              height: 160,
              child: IgnorePointer(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: point,
                    initialZoom: 16,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'id.garasin.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: point,
                          width: 36,
                          height: 36,
                          child: const Icon(
                            Icons.location_pin,
                            color: AppColors.primary,
                            size: 36,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.map_outlined,
                    size: 15, color: AppColors.textMuted),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Ketuk untuk buka di Google Maps',
                    style:
                        TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                  ),
                ),
                const Icon(Icons.chevron_right,
                    size: 16, color: AppColors.textMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JadwalSection extends ConsumerWidget {
  const _JadwalSection({required this.cabangId});
  final String cabangId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jadwal = ref.watch(cabangOperasionalProvider(cabangId));
    return jadwal.when(
      loading: () => const SkeletonList(itemCount: 7, itemHeight: 28),
      error: (e, _) => Text(friendlyApiError(e),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
      data: (list) {
        if (list.isEmpty) {
          return const _EmptyHint(text: 'Jadwal operasional belum diatur.');
        }
        final sorted = [...list]..sort((a, b) => a.hari.compareTo(b.hari));
        return Column(
          children: [
            for (final j in sorted)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(j.namaHari,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textSecondary)),
                    ),
                    const SizedBox(width: 8),
                    Text(j.jamRange,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: j.isLibur
                              ? AppColors.danger
                              : AppColors.textPrimary,
                        )),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LiburSection extends ConsumerWidget {
  const _LiburSection({required this.cabangId});
  final String cabangId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libur = ref.watch(cabangLiburProvider(cabangId));
    return libur.when(
      loading: () => const SkeletonList(itemCount: 3, itemHeight: 28),
      error: (e, _) => Text(friendlyApiError(e),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
      data: (list) {
        if (list.isEmpty) {
          return const _EmptyHint(text: 'Tidak ada jadwal libur khusus.');
        }
        return Column(
          children: [
            for (final l in list)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.event_busy,
                        size: 16, color: AppColors.danger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.tanggal != null
                                ? Formatters.dateFull(l.tanggal!)
                                : '-',
                            style: const TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                          if (l.keterangan != null &&
                              l.keterangan!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(l.keterangan!,
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(text,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
    );
  }
}
