import 'package:dio/dio.dart';

import 'repositories.dart';

/// Thrown when the feedback backend returns a non-success response so screens
/// can surface the server message (e.g. sudah pernah difeedback).
class FeedbackException implements Exception {
  final String message;
  FeedbackException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [FeedbackRepository] backed by the mitra-bengkel
/// `/api/feedback/*` endpoints.
class ApiFeedbackRepository implements FeedbackRepository {
  final Dio _dio;

  ApiFeedbackRepository(this._dio);

  @override
  Future<void> submit({
    required String transaksiId,
    required Map<String, int> ratings,
    String? komentar,
  }) async {
    final res = await _dio.post('/api/feedback/', data: {
      'transaksiId': int.tryParse(transaksiId) ?? transaksiId,
      'ratings': [
        for (final e in ratings.entries)
          {'kategori': e.key, 'rating': e.value},
      ],
      if (komentar != null && komentar.isNotEmpty) 'komentar': komentar,
    });
    final body = _asMap(res.data);
    if ((res.statusCode != 200 && res.statusCode != 201) ||
        body['status'] != true) {
      throw FeedbackException(_message(body, 'Gagal mengirim feedback'));
    }
  }

  @override
  Future<bool> exists(String transaksiId) async {
    final res = await _dio.get('/api/feedback/exists', queryParameters: {
      'transaksiId': int.tryParse(transaksiId) ?? transaksiId,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw FeedbackException(_message(body, 'Gagal memeriksa feedback'));
    }
    return _asMap(body['data'])['exists'] == true;
  }

  // ---------------------------------------------------------------------------

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
