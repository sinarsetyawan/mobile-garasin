import 'package:dio/dio.dart';

import '../models/models.dart';
import 'repositories.dart';

/// Thrown when the reminder backend returns a non-success response.
class ReminderException implements Exception {
  final String message;
  ReminderException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [ReminderRepository] backed by the mitra-bengkel
/// `/api/reminder` endpoints (customer service reminders).
class ApiReminderRepository implements ReminderRepository {
  final Dio _dio;

  ApiReminderRepository(this._dio);

  @override
  Future<List<Reminder>> list() async {
    final res = await _dio.get('/api/reminder', queryParameters: {
      'page': 1,
      'limit': 50,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw ReminderException(_message(body, 'Gagal mengambil reminder'));
    }
    final data = _asMap(body['data']);
    final items = data['items'];
    return items is List
        ? items
            .whereType<Map>()
            .map((e) => Reminder.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <Reminder>[];
  }

  @override
  Future<void> markDone(String id) => _action(id, 'done', 'Gagal menandai reminder selesai');

  @override
  Future<void> dismiss(String id) => _action(id, 'dismiss', 'Gagal mengabaikan reminder');

  // ---------------------------------------------------------------------------

  Future<void> _action(String id, String action, String fallback) async {
    final res = await _dio.post('/api/reminder/$id/$action');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw ReminderException(_message(body, fallback));
    }
  }

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
