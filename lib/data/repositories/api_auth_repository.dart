import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/utils/auth_utils.dart';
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
    final normalizedId = normalizeAuthIdentifier(identifier);
    final res = await _dio.post('/api/auth/login', data: {
      'email': normalizedId,
      'password': password,
      // Jalur email/password = provider "local"; backend mengisi provider_id
      // pada akun lama yang belum punya (jalur sosial mengirim provider sendiri).
      'provider': 'local',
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
    final tenants = _tenantsFromUser(user);

    return LoginResult(
      customer: customer,
      requiresTenantSelection: data['requires_tenant_selection'] == true,
      tenantOptions: tenants,
    );
  }

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async {
    final res = await _dio.put('/api/auth/profile', data: {
      'password': oldPassword,
      'newPassword': newPassword,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw AuthException(_message(body, 'Gagal mengubah password'));
    }
  }

  @override
  Future<Customer> register(String nama, String email, String noHp,
      String password, String kodeLangganan) async {
    final res = await _dio.post('/api/auth/register', data: {
      'nama': nama,
      'email': normalizeEmail(email),
      'noHp': noHp,
      'password': password,
      'kodeLangganan': kodeLangganan,
      // Registrasi via email/password disimpan dengan provider "local".
      'provider': 'local',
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
    final res = await _dio.post('/api/auth/forgot-password', data: {
      'email': normalizeEmail(email),
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw AuthException(_message(body, 'Gagal mengirim kode OTP'));
    }
  }

  @override
  Future<void> resetPasswordWithOtp(
      String email, String otp, String newPassword) async {
    final res = await _dio.post('/api/auth/reset-password', data: {
      'email': normalizeEmail(email),
      'otp': otp,
      'newPassword': newPassword,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw AuthException(_message(body, 'Gagal reset password'));
    }
  }

  @override
  Future<List<Tenant>> myTenants() async {
    // Daftar perusahaan didapat dari payload login (data.memberships).
    return const [];
  }

  @override
  Future<Tenant> selectTenant(String perusahaanId) async {
    final res = await _dio.post('/api/auth/select-perusahaan', data: {
      'perusahaanId': int.tryParse(perusahaanId) ?? perusahaanId,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw AuthException(_message(body, 'Gagal mengganti perusahaan'));
    }

    final data = _asMap(body['data']);
    _tokenStore.setTokens(
      access: data['access_token'] as String?,
      refresh: data['refresh_token'] as String?,
    );

    final user = _asMap(data['data']);
    final nama = (user['namaPerusahaan'] as String?);
    return Tenant(
      id: perusahaanId,
      nama: (nama == null || nama.isEmpty) ? 'GARASIN' : nama,
      alamat: '',
      statusPlatform: user['statusPlatform'] as String?,
      joinedAt: DateTime.now(),
    );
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

  @override
  Future<Customer> getProfile() async {
    final result = await _fetchProfilePayload();
    if (result == null) {
      throw AuthException('Gagal mengambil profil');
    }
    return result.customer;
  }

  @override
  Future<LoginResult?> fetchStoredSession() async {
    if (_tokenStore.accessToken == null || _tokenStore.accessToken!.isEmpty) {
      return null;
    }
    return _fetchProfilePayload();
  }

  Future<LoginResult?> _fetchProfilePayload() async {
    final res = await _dio.get('/api/auth/profile');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      return null;
    }

    final user = _asMap(body['data']);
    final customer = _customerFromUser(user);
    final tenants = _tenantsFromUser(user);

    return LoginResult(
      customer: customer,
      requiresTenantSelection: tenants.length > 1,
      tenantOptions: tenants,
    );
  }

  // ---------------------------------------------------------------------------

  Customer _customerFromUser(Map<String, dynamic> user) {
    String? str(String key) {
      final v = user[key];
      return (v is String && v.isNotEmpty) ? v : null;
    }

    DateTime? dt(String key) {
      final v = user[key];
      return v is String ? DateTime.tryParse(v)?.toLocal() : null;
    }

    return Customer(
      id: '${user['id'] ?? ''}',
      nama: (user['nama'] ?? '') as String,
      email: (user['email'] ?? '') as String,
      noHp: (user['noHp'] ?? '') as String,
      fotoUrl: str('fotoProfile'),
      alamat: str('alamat'),
      tanggalLahir: dt('tanggalLahir'),
      jenisKelamin: str('jenisKelamin'),
      status: str('status'),
      createdAt: dt('createdAt'),
      lastLoginAt: dt('lastLoginAt'),
    );
  }

  /// Daftar tenant dari `user.memberships`. Bila kosong (mis. payload lama),
  /// fallback ke satu tenant dari `namaPerusahaan`.
  List<Tenant> _tenantsFromUser(Map<String, dynamic> user) {
    final raw = user['memberships'];
    if (raw is List && raw.isNotEmpty) {
      return raw.map((m) => _tenantFromMembership(_asMap(m))).toList();
    }
    final nama = (user['namaPerusahaan'] as String?);
    if (nama == null || nama.isEmpty) return const [];
    return [
      Tenant(
        id: '${user['id'] ?? 'tenant'}',
        nama: nama,
        alamat: (user['alamat'] ?? '') as String,
        statusPlatform: user['statusPlatform'] as String?,
        joinedAt: DateTime.now(),
      ),
    ];
  }

  Tenant _tenantFromMembership(Map<String, dynamic> m) {
    final nama = (m['namaPerusahaan'] as String?);
    return Tenant(
      id: '${m['perusahaanId'] ?? ''}',
      nama: (nama == null || nama.isEmpty) ? 'GARASIN' : nama,
      alamat: '',
      statusPlatform: m['statusPlatform'] as String?,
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
