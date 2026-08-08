import 'package:dio/dio.dart';

import '../models/models.dart';
import 'repositories.dart';

/// Thrown when the vehicle backend returns a non-success response.
class VehicleException implements Exception {
  final String message;
  VehicleException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [VehicleRepository] backed by the mitra-bengkel
/// `/api/kendaraan` endpoint.
class ApiVehicleRepository implements VehicleRepository {
  final Dio _dio;

  ApiVehicleRepository(this._dio);

  @override
  Future<List<Vehicle>> list() async {
    final res = await _dio.get('/api/kendaraan');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw VehicleException(_message(body, 'Gagal mengambil kendaraan'));
    }

    final data = body['data'];
    return data is List
        ? data
            .whereType<Map>()
            .map((e) => Vehicle.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <Vehicle>[];
  }

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
