import 'package:dio/dio.dart';

import '../models/models.dart';
import 'repositories.dart';

/// Thrown when the promo backend returns a non-success response.
class PromoException implements Exception {
  final String message;
  PromoException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [PromoRepository] backed by the mitra-bengkel
/// `/api/promo` endpoint. Returns only active promos scoped to the active tenant.
class ApiPromoRepository implements PromoRepository {
  final Dio _dio;

  ApiPromoRepository(this._dio);

  @override
  Future<PromoPage> list({
    String? cabangId,
    String? search,
    int page = 1,
    int limit = 10,
  }) async {
    final res = await _dio.get('/api/promo/', queryParameters: {
      'page': page,
      'perPage': limit,
      if (cabangId != null && cabangId.isNotEmpty) 'cabangId': cabangId,
      if (search != null && search.isNotEmpty) 'search': search,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw PromoException(_message(body, 'Gagal mengambil promo'));
    }
    final data = _asMap(body['data']);
    final items = data['data'];
    final list = items is List
        ? items
            .whereType<Map>()
            .map((e) => Promo.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <Promo>[];
    return PromoPage(
      items: list,
      page: (data['currentPage'] as num?)?.toInt() ?? page,
      hasMore: data['hasNext'] == true,
    );
  }

  // ---------------------------------------------------------------------------

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
