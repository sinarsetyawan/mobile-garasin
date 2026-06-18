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

  // ---------------------------------------------------------------------------

  Antrian _mapAntrian(Map<String, dynamic> d) {
    return Antrian(
      id: '${d['id'] ?? ''}',
      nomorAntrian: (d['nomorAntrian'] as String?) ?? '',
      tenantNama: (d['tenantNama'] as String?) ?? '',
      stage: _stageFromApi(d['statusAntrian'] as String?),
      posisi: (d['posisi'] as num?)?.toInt() ?? 0,
      estimasiMenit: (d['estimasiMenit'] as num?)?.toInt() ?? 0,
    );
  }

  // Maps the backend status_antrian (AntrianStatus) to the app's progress stage.
  AntrianStage _stageFromApi(String? s) => switch (s?.toUpperCase()) {
        'CALLING' => AntrianStage.pemeriksaan,
        'ON_PROGRESS' => AntrianStage.pengerjaan,
        'DONE' => AntrianStage.selesai,
        _ => AntrianStage.menunggu,
      };

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
