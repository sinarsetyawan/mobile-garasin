import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:screen_protector/screen_protector.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/garasin_logo.dart';
import '../../core/widgets/gradient_button.dart';
import '../../providers/app_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _bioAvailable = false;

  @override
  void initState() {
    super.initState();
    // Cegah screenshot / tampil di app-switcher untuk melindungi kredensial.
    ScreenProtector.preventScreenshotOn();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    // Show the icon only when the device supports biometrics AND the user has
    // enabled biometric login via the Settings toggle.
    final available =
        await ref.read(biometricServiceProvider).canUseBiometricLogin();
    if (!mounted) return;
    setState(() => _bioAvailable = available);
  }

  @override
  void dispose() {
    ScreenProtector.preventScreenshotOff();
    _idCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  void _goAfterLogin() {
    if (ref.read(sessionProvider).hasActiveTenant) {
      context.go(Routes.home);
    } else {
      context.go(Routes.tenantSelection);
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref
          .read(sessionProvider.notifier)
          .login(_idCtrl.text.trim(), _pwCtrl.text);
      if (!mounted) return;
      setState(() => _loading = false);
      _goAfterLogin();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _loginWithBiometric() async {
    final biometric = ref.read(biometricServiceProvider);
    // Butuh login password sukses sebelumnya agar kredensial tersimpan.
    if (!await biometric.isEnabled()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Login dengan password dulu untuk mengaktifkan sidik jari / Face ID.'),
        ),
      );
      return;
    }
    // Membaca kredensial memunculkan prompt biometrik OS (gerbang sesungguhnya).
    // Null berarti dibatalkan / gagal / terkunci.
    final creds = await biometric.readCredentials();
    if (!mounted) return;
    if (creds == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Autentikasi sidik jari dibatalkan')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await ref
          .read(sessionProvider.notifier)
          .login(creds.id, creds.password);
      if (!mounted) return;
      setState(() => _loading = false);
      _goAfterLogin();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login biometrik gagal. Silakan masuk dengan password.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Full-screen gradient background ──────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1A2A6C), // deep navy
                  Color(0xFF1565C0), // royal blue
                  Color(0xFF0097A7), // teal
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          // ── Decorative circles ────────────────────────────────────────────
          Positioned(
            top: -60,
            right: -60,
            child: _glowCircle(200, AppColors.primaryLight.withValues(alpha: 0.15)),
          ),
          Positioned(
            bottom: 80,
            left: -80,
            child: _glowCircle(250, AppColors.secondary.withValues(alpha: 0.08)),
          ),
          // ── Content ───────────────────────────────────────────────────────
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  // Logo
                  const GarasinLogo(size: 84, onDark: true),
                  const SizedBox(height: 6),
                  const Text(
                    'GARASI INDONESIA',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      letterSpacing: 3,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // ── Form card ──────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 32,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Selamat Datang 👋',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Masuk untuk mengelola servis kendaraan Anda',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _label('Email / No HP'),
                          TextFormField(
                            controller: _idCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _inputDecoration(
                              hint: 'email@contoh.com',
                              icon: Icons.person_outline,
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Wajib diisi';
                              final isEmail = RegExp(
                                      r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$')
                                  .hasMatch(v);
                              final isPhone =
                                  RegExp(r'^[0-9]{8,15}$').hasMatch(v);
                              if (!isEmail && !isPhone) {
                                return 'Masukkan email atau nomor HP yang valid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _label('Password'),
                          TextFormField(
                            controller: _pwCtrl,
                            obscureText: _obscure,
                            decoration: _inputDecoration(
                              hint: '••••••••',
                              icon: Icons.lock_outline,
                              suffix: IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppColors.textMuted,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Wajib diisi';
                              if (v.length < 6) return 'Minimal 6 karakter';
                              return null;
                            },
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () =>
                                  context.push(Routes.forgotPassword),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: EdgeInsets.zero,
                              ),
                              child: const Text(
                                'Lupa Password?',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: GradientButton(
                                  label: 'Masuk',
                                  loading: _loading,
                                  onPressed: _login,
                                ),
                              ),
                              if (_bioAvailable) ...[
                                const SizedBox(width: 12),
                                _biometricIcon(),
                              ],
                            ],
                          ),
                          const SizedBox(height: 14),
                          _divider(),
                          const SizedBox(height: 12),
                          _socialButton(
                            icon: Icons.g_mobiledata,
                            label: 'Masuk dengan Google',
                            onTap: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun? ',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      GestureDetector(
                        onTap: () => context.push(Routes.register),
                        child: const Text(
                          'Daftar Sekarang',
                          style: TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _biometricIcon() => Tooltip(
        message: 'Masuk dengan Sidik Jari / Face ID',
        child: InkWell(
          onTap: _loading ? null : _loginWithBiometric,
          customBorder: const CircleBorder(),
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.08),
              border: Border.all(color: AppColors.primary, width: 1.5),
            ),
            child: const Icon(
              Icons.fingerprint,
              size: 30,
              color: AppColors.primary,
            ),
          ),
        ),
      );

  Widget _glowCircle(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      );

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
      suffixIcon: suffix,
      isDense: true,
      filled: true,
      fillColor: AppColors.surfaceMuted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppColors.textPrimary,
          ),
        ),
      );

  Widget _divider() => Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'atau',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      );

  Widget _socialButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 22, color: AppColors.textPrimary),
      label: Text(label, style: const TextStyle(fontSize: 14)),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
