import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushBooking = true;
  bool _pushPromo = true;
  bool _pushReminder = true;
  bool _biometric = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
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
            _toggle('Login dengan Biometrik', _biometric,
                (v) => setState(() => _biometric = v)),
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

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      title: Text(label, style: const TextStyle(fontSize: 14.5)),
      value: value,
      activeThumbColor: AppColors.primary,
      onChanged: onChanged,
    );
  }
}
