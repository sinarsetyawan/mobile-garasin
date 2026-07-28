import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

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

  static final _isoDate = DateFormat('yyyy-MM-dd');

  @override
  Future<List<ServiceHistory>> services({String? q, DateTime? start, DateTime? end}) async {
    final res = await _dio.get('/api/transaksi', queryParameters: {
      'status': 'history',
      'page': 1,
      'limit': 50,
      if (q != null && q.isNotEmpty) 'q': q,
      if (start != null) 'startDate': _isoDate.format(start),
      if (end != null) 'endDate': _isoDate.format(end),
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
  Future<List<SaleHistory>> sales({String? q, DateTime? start, DateTime? end}) async {
    final res = await _dio.get('/api/penjualan', queryParameters: {
      'status': '',
      'page': 1,
      'perPage': 50,
      if (q != null && q.isNotEmpty) 'q': q,
      if (start != null) 'startDate': _isoDate.format(start),
      if (end != null) 'endDate': _isoDate.format(end),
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

  @override
  Future<ServiceHistory> serviceById(String id) async {
    final res = await _dio.get('/api/transaksi/$id');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw HistoryException(_message(body, 'Gagal mengambil detail service'));
    }
    return ServiceHistory.fromJson(_asMap(body['data']));
  }

  @override
  Future<SaleHistory> saleById(String id) async {
    final res = await _dio.get('/api/penjualan/$id');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw HistoryException(_message(body, 'Gagal mengambil detail penjualan'));
    }
    return SaleHistory.fromJson(_asMap(body['data']));
  }

  // ---------------------------------------------------------------------------

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
