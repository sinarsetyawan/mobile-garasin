import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Base URL of the mitra-bengkel backend.
///
/// iOS simulator shares the host network, so `localhost` works directly.
/// Swap per run target:
///   - Android emulator   -> http://10.0.2.2:8082
///   - physical device    -> http://LAN-IP:8082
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
