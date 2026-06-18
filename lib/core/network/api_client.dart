import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
const String apiBaseUrl = 'http://localhost:8083';

/// In-memory holder for the JWT tokens. Not persisted across app restarts
/// (matches the current non-persistent session behaviour).
class TokenStore {
  String? accessToken;
  String? refreshToken;

  void setTokens({String? access, String? refresh}) {
    accessToken = access;
    refreshToken = refresh;
  }
  
  void clear() {
    accessToken = null;
    refreshToken = null;
  }
}

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());

Dio buildDio(TokenStore tokenStore) {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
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
