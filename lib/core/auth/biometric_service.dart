import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';

/// Stored credentials used to replay a login after a successful
/// biometric (fingerprint / Face ID) check.
typedef BiometricCredentials = ({String id, String password});

/// Outcome of a biometric prompt, so the UI can show a precise message.
enum BiometricAuthResult {
  /// User authenticated successfully.
  success,

  /// User cancelled or the scan failed (e.g. wrong finger).
  canceled,

  /// No fingerprint / face is enrolled on the device.
  /// On the iOS Simulator: Features → Touch ID/Face ID → Enrolled.
  notEnrolled,

  /// Device has no biometric hardware or no device passcode set.
  notAvailable,

  /// Too many failed attempts; biometrics temporarily/permanently locked.
  lockedOut,
}

/// Wraps device biometric authentication ([LocalAuthentication]) together with
/// encrypted credential storage ([FlutterSecureStorage]).
///
/// Because the backend session is not persisted across app restarts, biometric
/// login works by securely remembering the last successful login credentials
/// and replaying them after the device biometric is verified.
class BiometricService {
  BiometricService({
    LocalAuthentication? auth,
    FlutterSecureStorage? storage,
  })  : _auth = auth ?? LocalAuthentication(),
        _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;

  static const _kId = 'bio_id';
  static const _kPassword = 'bio_pw';

  /// True when the device has biometric hardware that can be used.
  Future<bool> isDeviceSupported() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported && canCheck;
    } on PlatformException {
      return false;
    }
  }

  /// Persist the credentials so future biometric logins can replay them.
  Future<void> saveCredentials(String id, String password) async {
    await _storage.write(key: _kId, value: id);
    await _storage.write(key: _kPassword, value: password);
  }

  /// Returns the stored credentials, or null if none have been saved.
  Future<BiometricCredentials?> readCredentials() async {
    final id = await _storage.read(key: _kId);
    final password = await _storage.read(key: _kPassword);
    if (id == null || password == null) return null;
    return (id: id, password: password);
  }

  /// Remove stored credentials (e.g. on logout).
  Future<void> clearCredentials() async {
    await _storage.delete(key: _kId);
    await _storage.delete(key: _kPassword);
  }

  /// True when biometric login is enabled (credentials have been stored via
  /// the Settings toggle).
  Future<bool> isEnabled() async => await readCredentials() != null;

  /// True when biometric login can be offered on the login screen: the device
  /// supports it AND the user has enabled it.
  Future<bool> canUseBiometricLogin() async {
    if (!await isDeviceSupported()) return false;
    return await isEnabled();
  }

  /// Prompt the user for biometric authentication and report a precise outcome.
  Future<BiometricAuthResult> authenticate() async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Masuk dengan sidik jari',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      return ok ? BiometricAuthResult.success : BiometricAuthResult.canceled;
    } on PlatformException catch (e) {
      switch (e.code) {
        case auth_error.notEnrolled:
          return BiometricAuthResult.notEnrolled;
        case auth_error.notAvailable:
        case auth_error.passcodeNotSet:
          return BiometricAuthResult.notAvailable;
        case auth_error.lockedOut:
        case auth_error.permanentlyLockedOut:
          return BiometricAuthResult.lockedOut;
        default:
          return BiometricAuthResult.canceled;
      }
    }
  }
}
