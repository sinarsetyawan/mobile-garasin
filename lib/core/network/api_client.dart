import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Base URL of the mitra-bengkel backend.
///
/// Swap per run target (backend listens on :8083):
///   - iOS simulator      -> http://localhost:8083
///   - Android emulator   -> http://10.0.2.2:8083
///   - physical device    -> `http://<Mac-LAN-IP>:8083`  (HP & Mac harus 1 Wi-Fi)
///
/// NOTE: a physical phone on cellular (4G/5G) cannot reach this private LAN IP.
/// Connect the phone to the same Wi-Fi as the Mac. Update the IP when the Mac's
/// network changes (run `ipconfig getifaddr en0`).
const String apiBaseUrl = 'http://10.0.2.2:8083';

/// Holds the JWT tokens. Kept in-memory so the Dio interceptor can read them
/// synchronously, and mirrored to [FlutterSecureStorage] so they survive any
/// provider re-creation and app restarts (previously the tokens were in-memory
/// only, which made the session fragile between screens).
class TokenStore {
  TokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  static const _kAccess = 'jwt_access';
  static const _kRefresh = 'jwt_refresh';
  static const _kLastTenant = 'last_tenant_id';

  String? accessToken;
  String? refreshToken;
  String? lastTenantId;

  /// Loads any persisted tokens into memory. Call once at startup before the
  /// first authenticated request.
  Future<void> hydrate() async {
    accessToken = await _storage.read(key: _kAccess);
    refreshToken = await _storage.read(key: _kRefresh);
    lastTenantId = await _storage.read(key: _kLastTenant);
  }

  /// Remembers the last tenant the user selected, so the next login can
  /// auto-select it instead of forcing the picker again.
  void setLastTenantId(String? tenantId) {
    lastTenantId = tenantId;
    if (tenantId == null) {
      _storage.delete(key: _kLastTenant);
    } else {
      _storage.write(key: _kLastTenant, value: tenantId);
    }
  }

  void setTokens({String? access, String? refresh}) {
    accessToken = access;
    refreshToken = refresh;
    // Persist asynchronously; the in-memory value is already usable.
    if (access == null) {
      _storage.delete(key: _kAccess);
    } else {
      _storage.write(key: _kAccess, value: access);
    }
    if (refresh == null) {
      _storage.delete(key: _kRefresh);
    } else {
      _storage.write(key: _kRefresh, value: refresh);
    }
  }

  void clear() {
    accessToken = null;
    refreshToken = null;
    _storage.delete(key: _kAccess);
    _storage.delete(key: _kRefresh);
    // lastTenantId sengaja TIDAK dihapus di sini agar bengkel aktif tetap
    // diingat lintas sesi login/logout, bukan cuma dalam satu sesi.
  }
}

/// Single app-wide token store. Hydrated in `main()` before `runApp`.
final tokenStore = TokenStore();

final tokenStoreProvider = Provider<TokenStore>((ref) => tokenStore);

Dio buildDio(TokenStore tokenStore) {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      // Beri server waktu sampai 1 menit untuk merespons; lewat itu request
      // dibatalkan (timeout) dan TIDAK di-hit ulang otomatis — user perlu
      // refresh manual (pull-to-refresh / tombol "Coba Lagi").
      connectTimeout: const Duration(minutes: 1),
      receiveTimeout: const Duration(minutes: 1),
      sendTimeout: const Duration(minutes: 1),
      contentType: Headers.jsonContentType,
      // Let us handle non-2xx ourselves so we can read the error message.
      validateStatus: (status) => status != null && status < 500,
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = tokenStore.accessToken;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );

  return dio;
}

final dioProvider = Provider<Dio>(
  (ref) => buildDio(ref.watch(tokenStoreProvider)),
);
