import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/biometric_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../providers/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _pushBooking = true;
  bool _pushPromo = true;
  bool _pushReminder = true;
  bool _biometric = false;
  bool _bioSupported = false;
  bool _bioBusy = false;

  @override
  void initState() {
    super.initState();
    _loadBiometricState();
  }

  Future<void> _loadBiometricState() async {
    final biometric = ref.read(biometricServiceProvider);
    final supported = await biometric.isDeviceSupported();
    final enabled = await biometric.isEnabled();
    if (!mounted) return;
    setState(() {
      _bioSupported = supported;
      _biometric = enabled;
    });
  }

  Future<void> _onBiometricChanged(bool value) async {
    if (_bioBusy) return;
    final biometric = ref.read(biometricServiceProvider);

    if (!value) {
      // Disable: remove stored credentials.
      setState(() => _bioBusy = true);
      await biometric.clearCredentials();
      if (!mounted) return;
      setState(() {
        _biometric = false;
        _bioBusy = false;
      });
      _snack('Login biometrik dimatikan');
      return;
    }

    // Enable: confirm device owner via biometric scan first.
    setState(() => _bioBusy = true);
    final result = await biometric.authenticate();
    if (!mounted) return;
    if (result != BiometricAuthResult.success) {
      setState(() => _bioBusy = false);
      _snack(_biometricMessage(result));
      return;
    }

    // Ask for the current password to store securely.
    final password = await _askPassword();
    if (!mounted) return;
    if (password == null || password.isEmpty) {
      setState(() => _bioBusy = false);
      return;
    }

    final email = ref.read(sessionProvider).customer?.email;
    if (email == null || email.isEmpty) {
      setState(() => _bioBusy = false);
      _snack('Sesi tidak valid. Silakan masuk ulang.');
      return;
    }

    await biometric.saveCredentialsAfterVerification(email, password);
    if (!mounted) return;
    setState(() {
      _biometric = true;
      _bioBusy = false;
    });
    _snack('Login biometrik diaktifkan');
  }

  Future<String?> _askPassword() {
    final ctrl = TextEditingController();
    var obscure = true;
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Konfirmasi Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan password Anda untuk mengaktifkan login biometrik.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                obscureText: obscure,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: '••••••••',
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: () => setLocal(() => obscure = !obscure),
                  ),
                ),
                onSubmitted: (v) => Navigator.pop(ctx, v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Aktifkan'),
            ),
          ],
        ),
      ),
    );
  }

  String _biometricMessage(BiometricAuthResult result) {
    switch (result) {
      case BiometricAuthResult.notEnrolled:
        return 'Biometrik belum diatur. Daftarkan sidik jari / Face ID di pengaturan perangkat lebih dulu.';
      case BiometricAuthResult.notAvailable:
        return 'Perangkat tidak mendukung biometrik atau kunci layar belum aktif.';
      case BiometricAuthResult.lockedOut:
        return 'Biometrik terkunci sementara. Coba lagi nanti atau gunakan password.';
      case BiometricAuthResult.canceled:
      case BiometricAuthResult.success:
        return 'Verifikasi sidik jari dibatalkan';
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      title: 'Pengaturan',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _group('Notifikasi', [
            _toggle('Notifikasi Booking', _pushBooking,
                (v) => setState(() => _pushBooking = v)),
            _toggle('Notifikasi Promo', _pushPromo,
                (v) => setState(() => _pushPromo = v)),
            _toggle('Reminder Servis', _pushReminder,
                (v) => setState(() => _pushReminder = v)),
          ]),
          const SizedBox(height: 16),
          _group('Keamanan', [
            _toggle(
              'Login dengan Biometrik',
              _biometric,
              _bioSupported && !_bioBusy ? _onBiometricChanged : null,
              subtitle: _bioSupported
                  ? 'Masuk dengan sidik jari / Face ID'
                  : 'Perangkat tidak mendukung biometrik',
            ),
          ]),
        ],
      ),
    );
  }

  Widget _group(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  fontSize: 13)),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool>? onChanged,
      {String? subtitle}) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      title: Text(label, style: const TextStyle(fontSize: 14.5)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
      value: value,
      activeThumbColor: AppColors.primary,
      onChanged: onChanged,
    );
  }
}
