import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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
  final _imagePicker = ImagePicker();
  bool _handled = false;
  bool _analyzingGallery = false;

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

  String? _extractCode(BarcodeCapture? capture) {
    if (capture == null) return null;
    return capture.barcodes
        .map((b) => b.rawValue)
        .firstWhere((v) => v != null && v.isNotEmpty, orElse: () => null);
  }

  Future<void> _completeWithCode(String code) async {
    if (_handled || !mounted) return;
    _handled = true;
    // Pop dulu agar layar scan langsung tertutup; stop kamera di background.
    // Urutan stop → pop bisa membuat widget unmount sebelum pop (khususnya
    // setelah baca QR dari galeri).
    final navigator = Navigator.of(context);
    unawaited(_controller.stop());
    navigator.pop(code);
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled || _analyzingGallery) return;
    final code = _extractCode(capture);
    if (code == null) return;
    unawaited(_completeWithCode(code));
  }

  void _showSnack(String message, {Color? backgroundColor}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor ?? AppColors.danger,
      ),
    );
  }

  Future<void> _pickFromGallery() async {
    if (_handled || _analyzingGallery) return;

    setState(() => _analyzingGallery = true);
    // Jeda live scan saat memilih dari galeri agar tidak bentrok dengan analyzeImage.
    await _controller.stop();

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );
      if (image == null || !mounted) return;

      final capture = await _controller.analyzeImage(image.path);
      final code = _extractCode(capture);
      if (code != null) {
        await _completeWithCode(code);
        return;
      }

      _showSnack('QR code tidak ditemukan di gambar. Coba foto lain.');
    } catch (e) {
      _showSnack('Gagal membaca gambar dari galeri. Periksa izin galeri di pengaturan.');
    } finally {
      if (mounted && !_handled) {
        setState(() => _analyzingGallery = false);
        unawaited(_controller.start());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final galleryBusy = _analyzingGallery;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Scan QR Check-in'),
        actions: [
          IconButton(
            tooltip: 'Pilih dari galeri',
            onPressed: galleryBusy ? null : _pickFromGallery,
            icon: const Icon(Icons.photo_library_outlined),
          ),
          IconButton(
            tooltip: 'Senter',
            onPressed: galleryBusy ? null : () => _controller.toggleTorch(),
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
          // Column, bukan Positioned dengan bottom offset tetap — supaya kotak
          // scan (di area Expanded) selalu centered di ruang YANG TERSISA di
          // atas kontrol bawah, tidak pernah bertumpukan walau teks instruksi
          // wrap lebih panjang atau layar lebih pendek.
          Column(
            children: [
              Expanded(child: _ScannerOverlay()),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  48 + MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: galleryBusy ? null : _pickFromGallery,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      icon: galleryBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.photo_library_outlined,
                              size: 20),
                      label: Text(
                        galleryBusy
                            ? 'Membaca QR...'
                            : 'Pilih QR dari galeri',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Arahkan kamera ke QR code di lokasi bengkel, atau pilih gambar QR dari galeri.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        shadows: [
                          Shadow(blurRadius: 6, color: Colors.black54)
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
