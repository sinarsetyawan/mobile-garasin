import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_colors.dart';

/// Full-screen camera that scans the QR code displayed at the bengkel location.
/// Pops with the scanned raw string on the first successful read, or `null` if
/// the user backs out / camera permission is denied.
class CheckinScanScreen extends StatefulWidget {
  const CheckinScanScreen({super.key});

  @override
  State<CheckinScanScreen> createState() => _CheckinScanScreenState();
}

class _CheckinScanScreenState extends State<CheckinScanScreen> {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    // mobile_scanner 7 no longer auto-starts the camera.
    unawaited(_controller.start());
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final code = capture.barcodes
        .map((b) => b.rawValue)
        .firstWhere((v) => v != null && v.isNotEmpty, orElse: () => null);
    if (code == null) return;
    _handled = true;
    unawaited(_controller.stop());
    Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Scan QR Check-in'),
        actions: [
          IconButton(
            tooltip: 'Senter',
            onPressed: () => _controller.toggleTorch(),
            icon: const Icon(Icons.flash_on),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) =>
                _PermissionError(error: error),
          ),
          _ScannerOverlay(),
          const Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Text(
              'Arahkan kamera ke QR code yang tersedia di lokasi bengkel.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                shadows: [Shadow(blurRadius: 6, color: Colors.black54)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A dimmed backdrop with a clear, primary-bordered cutout in the center.
class _ScannerOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 240,
        height: 240,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.primary, width: 3),
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

/// Shown when the camera can't start (most commonly: permission denied).
class _PermissionError extends StatelessWidget {
  const _PermissionError({required this.error});
  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final denied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography, color: Colors.white70, size: 64),
            const SizedBox(height: 16),
            Text(
              denied
                  ? 'Izin kamera ditolak. Aktifkan izin kamera di pengaturan untuk melakukan check-in.'
                  : 'Kamera tidak dapat dibuka. Coba lagi nanti.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }
}
