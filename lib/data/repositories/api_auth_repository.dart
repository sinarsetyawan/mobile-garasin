import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../models/models.dart';
import 'repositories.dart';

/// Thrown when the backend returns a non-success response so screens can show
/// the server's message (e.g. "Kode langganan tidak ditemukan").
class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [AuthRepository] backed by the mitra-bengkel
/// `/api/auth/*` endpoints.
class ApiAuthRepository implements AuthRepository {
  final Dio _dio;
  final TokenStore _tokenStore;

  ApiAuthRepository(this._dio, this._tokenStore);

  @override
  Future<LoginResult> login(String identifier, String password) async {
    final res = await _dio.post('/api/auth/login', data: {
      'email': identifier,
      'password': password,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw AuthException(_message(body, 'Login gagal'));
    }

    // Login nests the payload one level deeper: data.{access_token, data:user}.
    final data = _asMap(body['data']);
    _tokenStore.setTokens(
      access: data['access_token'] as String?,
      refresh: data['refresh_token'] as String?,
    );

    final user = _asMap(data['data']);
    final customer = _customerFromUser(user);
    final tenants = <Tenant>[_tenantFromUser(user)];

    return LoginResult(
      customer: customer,
      requiresTenantSelection: false,
      tenantOptions: tenants,
    );
  }

  @override
  Future<Customer> register(String nama, String email, String noHp,
      String password, String kodeLangganan) async {
    final res = await _dio.post('/api/auth/register', data: {
      'nama': nama,
      'email': email,
      'noHp': noHp,
      'password': password,
      'kodeLangganan': kodeLangganan,
    });
    final body = _asMap(res.data);
    if ((res.statusCode != 200 && res.statusCode != 201) ||
        body['status'] != true) {
      throw AuthException(_message(body, 'Registrasi gagal'));
    }
    return _customerFromUser(_asMap(body['data']));
  }

  @override
  Future<void> forgotPassword(String email) async {
    // No backend endpoint yet — no-op stub.
  }

  @override
  Future<List<Tenant>> myTenants() async {
    // Backend ties a customer to one perusahaan; nothing extra to fetch here.
    return const [];
  }

  @override
  Future<void> logout() async {
    try {
      await _dio.post('/api/auth/logout');
    } catch (_) {
      // Best-effort: clear local tokens regardless of network outcome.
    }
    _tokenStore.clear();
  }

  // ---------------------------------------------------------------------------

  Customer _customerFromUser(Map<String, dynamic> user) {
    return Customer(
      id: '${user['id'] ?? ''}',
      nama: (user['nama'] ?? '') as String,
      email: (user['email'] ?? '') as String,
      noHp: (user['noHp'] ?? '') as String,
      fotoUrl: (user['fotoProfile'] as String?)?.isEmpty ?? true
          ? null
          : user['fotoProfile'] as String,
      alamat: (user['alamat'] as String?)?.isEmpty ?? true
          ? null
          : user['alamat'] as String,
    );
  }

  Tenant _tenantFromUser(Map<String, dynamic> user) {
    final nama = (user['namaPerusahaan'] as String?);
    return Tenant(
      id: '${user['id'] ?? 'tenant'}',
      nama: (nama == null || nama.isEmpty) ? 'GARASIN' : nama,
      alamat: (user['alamat'] ?? '') as String,
      joinedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
