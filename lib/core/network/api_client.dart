import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Base URL of the mitra-bengkel backend, dipilih berdasar mode build.
///
/// - DEV (`flutter run`, debug/profile): default ke server lokal via HTTP.
///     - iOS simulator    -> http://localhost:8083
///     - Android emulator -> http://10.0.2.2:8083
///     - HP fisik dev     -> jalankan dengan
///           `--dart-define=API_BASE_URL=http://<Mac-LAN-IP>:8083`
///       (HP & Mac harus 1 Wi-Fi; cek IP: `ipconfig getifaddr en0`).
/// - RILIS (`flutter build --release`): WAJIB HTTPS. Otomatis memakai
///   [_prodBaseUrl]; bisa dioverride dengan `--dart-define=API_BASE_URL=https://...`.
///
/// HTTP cleartext hanya diizinkan untuk jaringan lokal saat dev (lihat
/// AndroidManifest debug & `NSAllowsLocalNetworking` di iOS). Domain publik
/// pada build rilis dipaksa lewat HTTPS.
const String _devBaseUrl = 'http://10.0.2.2:8083';

/// Domain backend produksi. GANTI ke domain asli sebelum rilis.
const String _prodBaseUrl = 'https://go.garasin.com';

/// Override manual lewat `--dart-define=API_BASE_URL=...` (berlaku di dev & rilis).
const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

final String apiBaseUrl = _envBaseUrl.isNotEmpty
    ? _envBaseUrl
    : (kReleaseMode ? _prodBaseUrl : _devBaseUrl);

/// Dipanggil saat sesi benar-benar kadaluarsa (refresh token gagal), supaya app
/// bisa mereset state dan kembali ke halaman login. Di-wire sekali di `main`.
void Function()? onSessionExpired;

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

  dio.interceptors.add(_AuthRefreshInterceptor(dio, tokenStore));

  return dio;
}

/// Menangani access token kadaluarsa: saat sebuah request balik dengan 401,
/// coba tukar `refresh_token` ke `/api/auth/refresh` lalu ulangi request asli.
/// Bila refresh gagal, bersihkan token dan panggil [onSessionExpired] (logout).
///
/// Karena `validateStatus` mengizinkan status < 500, respons 401 sampai ke
/// [onResponse] (bukan onError), jadi logika retry ditaruh di sana.
class _AuthRefreshInterceptor extends Interceptor {
  _AuthRefreshInterceptor(this._dio, this._store)
      // Dio "polos" tanpa interceptor, khusus memanggil endpoint refresh agar
      // tidak memicu rekursi bila refresh sendiri balik 401.
      : _refreshDio = Dio(BaseOptions(
          baseUrl: _dio.options.baseUrl,
          connectTimeout: _dio.options.connectTimeout,
          receiveTimeout: _dio.options.receiveTimeout,
          sendTimeout: _dio.options.sendTimeout,
          contentType: Headers.jsonContentType,
        ));

  final Dio _dio;
  final Dio _refreshDio;
  final TokenStore _store;

  /// Refresh single-flight: 401 yang datang bersamaan berbagi satu proses refresh.
  Future<bool>? _ongoing;

  static const _refreshPath = '/api/auth/refresh';
  static const _loginPath = '/api/auth/login';

  @override
  void onResponse(
      Response response, ResponseInterceptorHandler handler) async {
    final req = response.requestOptions;
    final shouldRefresh = response.statusCode == 401 &&
        req.extra['retried'] != true &&
        !req.path.contains(_refreshPath) &&
        !req.path.contains(_loginPath) &&
        (_store.refreshToken?.isNotEmpty ?? false);

    if (!shouldRefresh) {
      handler.next(response);
      return;
    }

    final ok = await (_ongoing ??= _refresh());
    _ongoing = null;

    if (!ok) {
      _store.clear();
      onSessionExpired?.call();
      handler.next(response); // teruskan 401 asli ke pemanggil
      return;
    }

    // Ulangi request asli sekali dengan access token yang baru.
    req.extra['retried'] = true;
    req.headers['Authorization'] = 'Bearer ${_store.accessToken}';
    try {
      final retried = await _dio.fetch(req);
      handler.resolve(retried);
    } catch (_) {
      handler.next(response);
    }
  }

  /// Menukar refresh token ke sepasang token baru. Mengembalikan true bila sukses.
  Future<bool> _refresh() async {
    final refresh = _store.refreshToken;
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final res = await _refreshDio.post(
        _refreshPath,
        data: {'refresh_token': refresh},
      );
      final body = res.data;
      if (res.statusCode == 200 && body is Map && body['status'] == true) {
        final data = body['data'];
        if (data is Map) {
          _store.setTokens(
            access: data['access_token'] as String?,
            refresh: data['refresh_token'] as String?,
          );
          return _store.accessToken?.isNotEmpty ?? false;
        }
      }
    } catch (_) {
      // fallthrough -> false
    }
    return false;
  }
}

final dioProvider = Provider<Dio>(
  (ref) => buildDio(ref.watch(tokenStoreProvider)),
);
