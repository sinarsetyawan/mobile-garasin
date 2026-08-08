import 'dart:async';

import 'package:flutter/foundation.dart';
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
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return await _freshAndroidPosition();
    }
    final settings = defaultTargetPlatform == TargetPlatform.iOS
        ? AppleSettings(
            accuracy: LocationAccuracy.best,
            activityType: ActivityType.other,
            pauseLocationUpdatesAutomatically: false,
            timeLimit: const Duration(seconds: 15),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15),
          );
    return await Geolocator.getCurrentPosition(locationSettings: settings);
  } on TimeoutException {
    throw LocationException(
      'Gagal mendapatkan lokasi. Pastikan GPS aktif lalu coba lagi.',
    );
  } catch (_) {
    throw LocationException('Gagal mendapatkan lokasi. Coba lagi.');
  }
}

/// Android FusedLocationProvider often returns a stale last-known fix — common
/// on emulators after changing Extended Controls > Location. A short-lived stream
/// with [distanceFilter] 0 picks up injected coordinates more reliably.
Future<Position> _freshAndroidPosition() async {
  final settings = AndroidSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 0,
    intervalDuration: const Duration(milliseconds: 500),
    timeLimit: const Duration(seconds: 15),
  );

  try {
    return await Geolocator.getPositionStream(locationSettings: settings)
        .first
        .timeout(const Duration(seconds: 15));
  } on TimeoutException {
    return Geolocator.getCurrentPosition(locationSettings: settings);
  }
}
