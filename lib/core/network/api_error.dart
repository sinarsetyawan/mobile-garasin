import 'package:dio/dio.dart';

/// True bila [e] adalah kegagalan timeout dari Dio (server tidak merespons
/// dalam batas waktu yang dikonfigurasi di [buildDio]).
bool isTimeout(Object e) =>
    e is DioException &&
    (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout);

/// Memetakan error jaringan menjadi pesan berbahasa Indonesia yang ramah untuk
/// ditampilkan di UI. Untuk exception repository (mis. HistoryException) yang
/// sudah membawa pesan sendiri, `toString()`-nya dipakai apa adanya.
String friendlyApiError(Object e) {
  if (isTimeout(e)) {
    return 'Koneksi timeout. Server tidak merespons dalam 1 menit. '
        'Tarik untuk memuat ulang atau tekan Coba Lagi.';
  }
  if (e is DioException) {
    if (e.type == DioExceptionType.connectionError) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
    }
    return e.message ?? 'Terjadi kesalahan jaringan.';
  }
  return e.toString();
}
