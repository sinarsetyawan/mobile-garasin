import 'package:dio/dio.dart';

import '../models/models.dart';
import 'repositories.dart';

/// Thrown when the notification backend returns a non-success response.
class NotificationException implements Exception {
  final String message;
  NotificationException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [NotificationRepository] backed by the mitra-bengkel
/// (Go) `/api/notification` endpoints. Notifications are written by the Java
/// service on antrian status changes; this app reads the shared history.
class ApiNotificationRepository implements NotificationRepository {
  final Dio _dio;

  ApiNotificationRepository(this._dio);

  @override
  Future<NotificationPage> list({int page = 1, int limit = 10}) async {
    final res = await _dio.get('/api/notification', queryParameters: {
      'page': page,
      'limit': limit,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw NotificationException(_message(body, 'Gagal mengambil notifikasi'));
    }
    final data = _asMap(body['data']);
    final items = data['items'];
    final list = items is List
        ? items
            .whereType<Map>()
            .map((e) => NotificationItem.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <NotificationItem>[];
    return NotificationPage(
      items: list,
      page: (data['page'] as num?)?.toInt() ?? page,
      hasMore: data['hasMore'] == true,
    );
  }

  @override
  Future<int> unreadCount() async {
    final res = await _dio.get('/api/notification/unread-count');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      return 0;
    }
    final data = _asMap(body['data']);
    final count = data['unreadCount'];
    return count is num ? count.toInt() : 0;
  }

  @override
  Future<void> markRead(String id) async {
    final res = await _dio.put('/api/notification/$id/read');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw NotificationException(_message(body, 'Gagal menandai notifikasi'));
    }
  }

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
