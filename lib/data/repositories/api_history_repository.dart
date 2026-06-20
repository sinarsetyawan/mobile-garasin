import 'package:dio/dio.dart';

import '../models/models.dart';
import 'repositories.dart';

/// Thrown when the history backend returns a non-success response.
class HistoryException implements Exception {
  final String message;
  HistoryException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [HistoryRepository] backed by the mitra-bengkel
/// `/api/transaksi` endpoint (customer service history).
class ApiHistoryRepository implements HistoryRepository {
  final Dio _dio;

  ApiHistoryRepository(this._dio);

  @override
  Future<List<ServiceHistory>> services() async {
    final res = await _dio.get('/api/transaksi', queryParameters: {
      'status': 'history',
      'page': 1,
      'limit': 50,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw HistoryException(_message(body, 'Gagal mengambil riwayat service'));
    }
    final data = _asMap(body['data']);
    final items = data['items'];
    return items is List
        ? items
            .whereType<Map>()
            .map((e) => ServiceHistory.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <ServiceHistory>[];
  }

  @override
  Future<List<SaleHistory>> sales() async {
    final res = await _dio.get('/api/penjualan', queryParameters: {
      'status': '',
      'page': 1,
      'perPage': 50,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw HistoryException(_message(body, 'Gagal mengambil riwayat penjualan'));
    }
    // PaginationResponse: { data: [...], currentPage, totalItems, ... }
    final data = _asMap(body['data']);
    final items = data['data'];
    return items is List
        ? items
            .whereType<Map>()
            .map((e) => SaleHistory.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <SaleHistory>[];
  }

  // ---------------------------------------------------------------------------

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
