import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/error_retry.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../core/widgets/skeleton.dart';
import '../../providers/app_providers.dart';

/// Read-only "Profil Saya" — personal info of the logged-in customer pulled
/// fresh from /api/auth/profile.
class ProfileDetailScreen extends ConsumerWidget {
  const ProfileDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return GradientScaffold(
      title: 'Profil Saya',
      body: profile.when(
        loading: () => const SkeletonList(itemHeight: 64),
        error: (e, _) => ErrorRetry(
          error: e,
          onRetry: () => ref.invalidate(profileProvider),
        ),
        data: (c) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(profileProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GlassCard(
                border: Border.all(color: AppColors.border),
                child: Column(
                  children: [
                    _Row(icon: Icons.person_outline, label: 'Nama', value: c.nama),
                    _Row(icon: Icons.email_outlined, label: 'Email', value: c.email),
                    _Row(
                        icon: Icons.phone_outlined,
                        label: 'No. HP',
                        value: _orDash(c.noHp)),
                    _Row(
                        icon: Icons.place_outlined,
                        label: 'Alamat',
                        value: _orDash(c.alamat)),
                    _Row(
                        icon: Icons.cake_outlined,
                        label: 'Tanggal Lahir',
                        value: c.tanggalLahir != null
                            ? Formatters.date(c.tanggalLahir!)
                            : '-'),
                    _Row(
                        icon: Icons.wc_outlined,
                        label: 'Jenis Kelamin',
                        value: _genderLabel(c.jenisKelamin)),
                    _Row(
                        icon: Icons.verified_user_outlined,
                        label: 'Status',
                        value: _statusLabel(c.status)),
                    _Row(
                        icon: Icons.event_outlined,
                        label: 'Terdaftar',
                        value: c.createdAt != null
                            ? Formatters.dateTime(c.createdAt!)
                            : '-'),
                    _Row(
                        icon: Icons.login_outlined,
                        label: 'Login Terakhir',
                        value: c.lastLoginAt != null
                            ? Formatters.dateTime(c.lastLoginAt!)
                            : '-',
                        last: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _orDash(String? v) => (v != null && v.isNotEmpty) ? v : '-';

  static String _genderLabel(String? g) {
    switch ((g ?? '').toUpperCase()) {
      case 'L':
      case 'LAKI_LAKI':
      case 'LAKI-LAKI':
      case 'MALE':
        return 'Laki-laki';
      case 'P':
      case 'PEREMPUAN':
      case 'FEMALE':
        return 'Perempuan';
      default:
        return '-';
    }
  }

  static String _statusLabel(String? s) {
    switch ((s ?? '').trim()) {
      case '1':
      case 'ACTIVE':
        return 'Aktif';
      case '0':
      case 'INACTIVE':
        return 'Nonaktif';
      default:
        return s == null || s.isEmpty ? '-' : s;
    }
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.textMuted)),
                    const SizedBox(height: 2),
                    Text(value,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!last) const Divider(height: 1),
      ],
    );
  }
}
