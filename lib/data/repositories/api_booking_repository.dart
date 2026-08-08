import 'package:dio/dio.dart';

import '../models/models.dart';
import 'repositories.dart';

/// Thrown when the booking backend returns a non-success response so screens can
/// surface the server message (e.g. quota full / double booking).
class BookingException implements Exception {
  final String message;
  BookingException(this.message);

  @override
  String toString() => message;
}

/// Live implementation of [BookingRepository] backed by the mitra-bengkel
/// `/api/booking/*` endpoints.
class ApiBookingRepository implements BookingRepository {
  final Dio _dio;

  ApiBookingRepository(this._dio);

  @override
  Future<BookingPage> list({
    required String status,
    int page = 1,
    int limit = 10,
  }) async {
    final res = await _dio.get('/api/booking/', queryParameters: {
      'status': status,
      'page': page,
      'limit': limit,
    });
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw BookingException(_message(body, 'Gagal mengambil booking'));
    }
    final data = _asMap(body['data']);
    final items = data['items'];
    final list = items is List
        ? items
            .whereType<Map>()
            .map((e) => Booking.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <Booking>[];
    return BookingPage(
      items: list,
      page: (data['page'] as num?)?.toInt() ?? page,
      hasMore: data['hasMore'] == true,
    );
  }

  @override
  Future<List<Bengkel>> bengkel() async {
    final res = await _dio.get('/api/booking/bengkel');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw BookingException(_message(body, 'Gagal mengambil bengkel'));
    }
    final data = body['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => Bengkel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<List<Bengkel>> bengkelNearby(double lat, double lng) async {
    final res = await _dio.get('/api/booking/bengkel/nearby',
        queryParameters: {'lat': lat, 'lng': lng});
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw BookingException(_message(body, 'Gagal mengambil bengkel terdekat'));
    }
    final data = body['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => Bengkel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<List<JadwalOperasional>> operasional(String cabangId) async {
    final res = await _dio.get('/api/booking/bengkel/$cabangId/operasional');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw BookingException(_message(body, 'Gagal mengambil jadwal operasional'));
    }
    final data = body['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => JadwalOperasional.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<List<LiburKhusus>> liburKhusus(String cabangId) async {
    final res =
        await _dio.get('/api/booking/bengkel/$cabangId/operasional-khusus');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw BookingException(_message(body, 'Gagal mengambil libur khusus'));
    }
    final data = body['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => LiburKhusus.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<PublishedLayananPage> fetchPublishedLayanan(
    String cabangId, {
    int page = 1,
    int limit = 20,
    String? query,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'limit': limit,
    };
    final q = query?.trim();
    if (q != null && q.isNotEmpty) {
      params['q'] = q;
    }
    final res = await _dio.get(
      '/api/booking/bengkel/$cabangId/layanan',
      queryParameters: params,
    );
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw BookingException(_message(body, 'Gagal mengambil layanan'));
    }
    final data = _asMap(body['data']);
    final items = data['items'];
    final list = items is List
        ? items
            .whereType<Map>()
            .map((e) => PublishedLayanan.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <PublishedLayanan>[];
    return PublishedLayananPage(
      items: list,
      page: (data['page'] as num?)?.toInt() ?? page,
      total: (data['total'] as num?)?.toInt() ?? list.length,
      hasMore: data['hasMore'] == true,
    );
  }

  @override
  Future<Booking> create(
    String cabangId,
    DateTime tanggal, {
    String? keluhan,
    List<String>? layananIds,
  }) async {
    final payload = <String, dynamic>{
      'cabangId': int.tryParse(cabangId) ?? cabangId,
      'tanggalBooking': _dateOnly(tanggal),
    };
    if (keluhan != null && keluhan.trim().isNotEmpty) {
      payload['keluhan'] = keluhan.trim();
    }
    if (layananIds != null && layananIds.isNotEmpty) {
      payload['layananIds'] = layananIds
          .map((id) => int.tryParse(id))
          .whereType<int>()
          .toList();
    }
    final res = await _dio.post('/api/booking/', data: payload);
    final body = _asMap(res.data);
    if ((res.statusCode != 200 && res.statusCode != 201) ||
        body['status'] != true) {
      throw BookingException(_message(body, 'Gagal membuat booking'));
    }
    return Booking.fromJson(_asMap(body['data']));
  }

  @override
  Future<void> cancel(String id) async {
    final res = await _dio.post('/api/booking/$id/cancel');
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw BookingException(_message(body, 'Gagal membatalkan booking'));
    }
  }

  @override
  Future<Booking> checkIn(String id, String kodeCabang, {double? lat, double? lng}) async {
    final res = await _dio.post(
      '/api/booking/$id/checkin',
      data: {
        'kodeCabang': kodeCabang,
        'latitude': ?lat,
        'longitude': ?lng,
      },
    );
    final body = _asMap(res.data);
    if (res.statusCode != 200 || body['status'] != true) {
      throw BookingException(_message(body, 'Gagal check-in booking'));
    }
    return Booking.fromJson(_asMap(body['data']));
  }

  // ---------------------------------------------------------------------------

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> _asMap(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  String _message(Map<String, dynamic> body, String fallback) {
    final m = body['message'];
    return (m is String && m.isNotEmpty) ? m : fallback;
  }
}
