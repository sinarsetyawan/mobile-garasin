import 'package:dio/dio.dart';

import '../models/models.dart';
import 'repositories.dart';

class AntrianException implements Exception {
  final String message;
  AntrianException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [AntrianRepository] backed by the mitra-bengkel
/// `/api/antrian/*` endpoints.
class ApiAntrianRepository implements AntrianRepository {
  final Dio _dio;

  ApiAntrianRepository(this._dio);

  @override
  Future<Antrian?> current() async {
    final res = await _dio.get('/api/antrian/current');
    if (res.statusCode == 404) return null;

    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw AntrianException(_message(body, 'Gagal mengambil antrian'));
    }

    final data = _asMap(body['data']);
    return _mapAntrian(data);
  }

  @override
  Future<List<Antrian>> history() async {
    final res = await _dio.get('/api/antrian/history');

    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw AntrianException(_message(body, 'Gagal mengambil riwayat antrian'));
    }

    final data = body['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => _mapAntrian(e.cast<String, dynamic>()))
        .toList();
  }

  // ---------------------------------------------------------------------------

  Antrian _mapAntrian(Map<String, dynamic> d) {
    return Antrian(
      id: '${d['id'] ?? ''}',
      nomorAntrian: (d['nomorAntrian'] as String?) ?? '',
      tenantNama: (d['tenantNama'] as String?) ?? '',
      status: _statusFromApi(d['statusAntrian'] as String?),
      posisi: (d['posisi'] as num?)?.toInt() ?? 0,
      estimasiMenit: (d['estimasiMenit'] as num?)?.toInt() ?? 0,
      durasiPengerjaanMenit: (d['durasiPengerjaanMenit'] as num?)?.toInt(),
      durasiLayananMenit: (d['durasiLayananMenit'] as num?)?.toInt(),
      perkiraanDipanggil: _parseDateTime(d['perkiraanDipanggil'] as String?),
      perkiraanSelesai: _parseDateTime(d['perkiraanSelesai'] as String?),
      disarankanDatang: _parseDateTime(d['disarankanDatang'] as String?),
      tanggal: _parseDateTime(d['tanggal'] as String?),
      nomorLoket: (d['nomorLoket'] as num?)?.toInt(),
    );
  }

  // Maps the backend status_antrian string 1:1 to [AntrianStatus].
  AntrianStatus _statusFromApi(String? s) => switch (s?.toUpperCase()) {
        'CALLING' => AntrianStatus.calling,
        'ON_PROGRESS' => AntrianStatus.onProgress,
        'DONE' => AntrianStatus.done,
        'SKIPPED' => AntrianStatus.skipped,
        'CANCEL' => AntrianStatus.cancel,
        _ => AntrianStatus.waiting,
      };

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }

  /// Parses RFC3339 from API and normalizes to local wall-clock time.
  DateTime? _parseDateTime(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;
    return parsed.toLocal();
  }
}
