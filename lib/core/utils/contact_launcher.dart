import 'package:url_launcher/url_launcher.dart';

/// Helpers untuk menghubungi cabang via WhatsApp atau telepon.
class ContactLauncher {
  ContactLauncher._();

  /// Normalisasi nomor telepon Indonesia ke format internasional tanpa tanda
  /// (mis. "0812-3456" / "+62 812" / "024-7654321" -> "62...").
  static String _normalize(String telepon) {
    var digits = telepon.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    } else if (!digits.startsWith('62')) {
      digits = '62$digits';
    }
    return digits;
  }

  /// Buka WhatsApp ke nomor cabang. Tidak melakukan apa-apa bila nomor kosong.
  static Future<void> openWhatsApp(String? telepon, {String? pesan}) async {
    if (telepon == null || telepon.trim().isEmpty) return;
    final num = _normalize(telepon);
    final query = (pesan != null && pesan.isNotEmpty)
        ? '?text=${Uri.encodeComponent(pesan)}'
        : '';
    final uri = Uri.parse('https://wa.me/$num$query');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Buka dialer telepon dengan nomor cabang terisi.
  static Future<void> openDial(String? telepon) async {
    if (telepon == null || telepon.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: telepon.trim());
    await launchUrl(uri);
  }

  /// Buka lokasi cabang di Google Maps.
  static Future<void> openMaps(double lat, double lng) async {
    final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Buka halaman kebijakan privasi di browser eksternal.
  static Future<void> openPrivacyPolicy() async {
    final uri = Uri.parse('https://garasin.com/kebijakan-privasi');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
