import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../router/app_router.dart';
import '../router/routes.dart';

/// Global messenger so FCM foreground messages can show a SnackBar from outside
/// the widget tree.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Background isolate handler — must be a top-level function.
///
/// No-op: the OS already shows the tray notification; the in-app inbox is
/// fetched from the backend (`/api/notification`) when opened.
@pragma('vm:entry-point')
Future<void> fcmBackgroundHandler(RemoteMessage message) async {}

/// Thin wrapper around FirebaseMessaging that syncs the device token with the
/// backend and routes notification taps. All methods are best-effort: failures
/// (e.g. Firebase not configured, iOS Simulator without APNs) are swallowed so
/// they never break auth or the inbox.
class FcmService {
  FcmService(this._dio);

  final Dio _dio;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  bool _listenersReady = false;

  /// Sets up foreground + tap listeners once (idempotent). Safe to call at
  /// startup; handles a cold-start tap via [FirebaseMessaging.getInitialMessage].
  Future<void> initListeners() async {
    if (_listenersReady) return;
    _listenersReady = true;
    try {
      FirebaseMessaging.onMessage.listen(_showForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
      final initial = await _messaging.getInitialMessage();
      if (initial != null) _handleTap(initial);
    } catch (e) {
      debugPrint('FCM initListeners gagal: $e');
    }
  }

  /// Requests permission, registers the device token with the backend, and
  /// keeps it in sync on refresh. Call after a successful login.
  Future<void> registerToken() async {
    try {
      await _messaging.requestPermission();
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _sendToken(token);
      }
      _messaging.onTokenRefresh.listen(_sendToken);
    } catch (e) {
      debugPrint('FCM registerToken gagal: $e');
    }
  }

  /// Clears the device token on the backend (best-effort). Call before logout
  /// clears the JWT, so the authenticated DELETE succeeds.
  Future<void> clearToken() async {
    try {
      await _dio.delete('/api/notification/device-token');
      await _messaging.deleteToken();
    } catch (e) {
      debugPrint('FCM clearToken gagal: $e');
    }
  }

  Future<void> _sendToken(String token) async {
    try {
      await _dio.post('/api/notification/device-token', data: {
        'deviceToken': token,
        'deviceType':
            defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID',
      });
    } catch (e) {
      debugPrint('FCM kirim token gagal: $e');
    }
  }

  void _showForeground(RemoteMessage message) {
    final n = message.notification;
    final title = n?.title ?? message.data['title'] ?? 'Notifikasi';
    final body = n?.body ?? message.data['message'] ?? '';
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(body.isEmpty ? title : '$title\n$body'),
        action: SnackBarAction(label: 'Lihat', onPressed: () => _handleTap(message)),
      ),
    );
  }

  void _handleTap(RemoteMessage message) {
    final type = (message.data['type'] ?? '').toString().toUpperCase();
    if (type.startsWith('ANTRIAN')) {
      appRouter.push(Routes.antrian);
    } else {
      appRouter.push(Routes.notifications);
    }
  }
}
