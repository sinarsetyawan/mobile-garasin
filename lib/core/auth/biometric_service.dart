import 'dart:convert';

import 'package:biometric_storage/biometric_storage.dart';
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

/// Wraps device biometric authentication together with **auth-bound** credential
/// storage.
///
/// The login password is kept in [BiometricStorage] (Android Keystore / iOS
/// Keychain) with `authenticationRequired: true`, so the OS only decrypts it
/// *after* a successful biometric check — the gate is cryptographic, not merely
/// a UI check. A separate, non-secret marker in [FlutterSecureStorage] records
/// whether biometric login is enabled, so we can show the fingerprint icon
/// without triggering a biometric prompt.
///
/// [LocalAuthentication] is still used for the explicit "confirm it's you" step
/// when enabling the feature from Settings.
class BiometricService {
  BiometricService({
    LocalAuthentication? auth,
    BiometricStorage? vault,
    FlutterSecureStorage? markerStorage,
  })  : _auth = auth ?? LocalAuthentication(),
        _vault = vault ?? BiometricStorage(),
        _marker = markerStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final LocalAuthentication _auth;
  final BiometricStorage _vault;
  final FlutterSecureStorage _marker;

  /// Name of the biometric-protected storage file holding the credentials JSON.
  static const _kVaultKey = 'bio_credentials';

  /// Non-secret flag ("1") that tells the login screen biometric is enabled.
  static const _kEnabledMarker = 'bio_enabled';

  static const _promptInfo = PromptInfo(
    androidPromptInfo: AndroidPromptInfo(
      title: 'Masuk dengan biometrik',
      subtitle: 'Verifikasi sidik jari / Face ID untuk melanjutkan',
      negativeButton: 'Batal',
    ),
    iosPromptInfo: IosPromptInfo(
      saveTitle: 'Verifikasi untuk menyimpan login biometrik',
      accessTitle: 'Verifikasi untuk masuk',
    ),
  );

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

  Future<BiometricStorageFile> _storage() => _vault.getStorage(
        _kVaultKey,
        options: StorageFileInitOptions(authenticationRequired: true),
      );

  Future<BiometricStorageFile> _storageForSetup() => _vault.getStorage(
        _kVaultKey,
        options: StorageFileInitOptions(authenticationRequired: false),
      );

  /// Persist the credentials in biometric-protected storage so future logins can
  /// replay them only after a successful biometric check.
  Future<void> saveCredentials(String id, String password) async {
    final store = await _storage();
    await store.write(
      jsonEncode({'id': id, 'password': password}),
      promptInfo: _promptInfo,
    );
    await _marker.write(key: _kEnabledMarker, value: '1');
  }

  /// Saves credentials after [authenticate] already succeeded in Settings, so
  /// the user is not prompted a second time during enrollment.
  Future<void> saveCredentialsAfterVerification(
      String id, String password) async {
    final store = await _storageForSetup();
    await store.write(jsonEncode({'id': id, 'password': password}));
    await _marker.write(key: _kEnabledMarker, value: '1');
  }

  /// Reads the stored credentials. **Triggers a biometric prompt** — the OS only
  /// releases the secret after a successful check. Returns null if biometric is
  /// not enabled, or if the check was cancelled / failed.
  Future<BiometricCredentials?> readCredentials() async {
    if (!await isEnabled()) return null;
    try {
      final store = await _storage();
      final raw = await store.read(promptInfo: _promptInfo);
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final id = map['id'] as String?;
      final password = map['password'] as String?;
      if (id == null || password == null) return null;
      return (id: id, password: password);
    } on AuthException {
      // User cancelled / locked out / failed — treat as "no credentials".
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Remove stored credentials (e.g. on logout or when disabling the feature).
  Future<void> clearCredentials() async {
    await _marker.delete(key: _kEnabledMarker);
    try {
      final store = await _storageForSetup();
      await store.delete();
    } catch (_) {
      // Best-effort: the marker is already gone, so login won't offer biometric.
    }
    try {
      final store = await _storage();
      await store.delete();
    } catch (_) {
      // Best-effort cleanup for legacy auth-bound vault files.
    }
  }

  /// True when biometric login is enabled. Reads only the non-secret marker, so
  /// it does NOT trigger a biometric prompt.
  Future<bool> isEnabled() async =>
      (await _marker.read(key: _kEnabledMarker)) == '1';

  /// True when biometric login can be offered on the login screen: the device
  /// supports it AND the user has enabled it.
  Future<bool> canUseBiometricLogin() async {
    if (!await isDeviceSupported()) return false;
    return await isEnabled();
  }

  /// Prompt the user for biometric authentication and report a precise outcome.
  /// Used for the explicit "confirm it's you" step when enabling the feature.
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
