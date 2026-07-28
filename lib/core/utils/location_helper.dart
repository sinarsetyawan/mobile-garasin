import 'package:geolocator/geolocator.dart';

/// Thrown by [currentPosition] with a user-facing Indonesian message.
class LocationException implements Exception {
  LocationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Resolves the device's current GPS position, requesting permission and
/// ensuring location services are on. Throws [LocationException] (rather than
/// returning null) so callers can surface it uniformly via [AsyncValue]/
/// `friendlyApiError` or a try/catch snackbar.
Future<Position> currentPosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw LocationException('Aktifkan layanan lokasi (GPS) untuk melanjutkan.');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw LocationException('Izin lokasi diperlukan untuk melanjutkan.');
  }
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  } catch (_) {
    throw LocationException('Gagal mendapatkan lokasi. Coba lagi.');
  }
}
