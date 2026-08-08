import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/app_providers.dart';
import '../router/app_router.dart';
import '../router/routes.dart';
import '../theme/app_colors.dart';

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
  FcmService(this._dio, this._ref);

  final Dio _dio;
  final Ref _ref;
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
    final type = (message.data['type'] ?? '').toString().toUpperCase();
    if (type.startsWith('ANTRIAN')) {
      _ref.invalidate(antrianProvider);
    }

    final n = message.notification;
    final title = n?.title ?? message.data['title'] ?? 'Notifikasi';
    final body = n?.body ?? message.data['message'] ?? '';
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.deepNavy,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.notifications_active,
                  color: AppColors.secondary, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5)),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(body,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12.5)),
                  ],
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'Lihat',
          textColor: AppColors.secondaryLight,
          onPressed: () => _handleTap(message),
        ),
      ),
    );
  }

  void _navigateFromNotification(void Function(GoRouter router) navigate) {
    // FCM callbacks can fire mid-frame; defer so GoRouter doesn't collide with
    // the shell navigator's reserved route keys.
    WidgetsBinding.instance.addPostFrameCallback((_) => navigate(appRouter));
  }

  Future<void> _handleTap(RemoteMessage message) async {
    final type = (message.data['type'] ?? '').toString().toUpperCase();
    final referenceId = message.data['referenceId']?.toString();

    if (type.startsWith('ANTRIAN')) {
      _ref.invalidate(antrianProvider);
      _navigateFromNotification((router) => router.go(Routes.antrian));
      return;
    }

    if (type == 'TRANSAKSI_LUNAS' && referenceId != null) {
      try {
        final history =
            await _ref.read(historyRepositoryProvider).serviceById(referenceId);
        _navigateFromNotification(
          (router) => router.push(Routes.historyServiceDetail, extra: history),
        );
      } catch (e) {
        debugPrint('FCM deep-link servis gagal: $e');
        _navigateFromNotification(
          (router) => router.push(Routes.notifications),
        );
      }
      return;
    }

    if (type == 'PENJUALAN_LUNAS' && referenceId != null) {
      try {
        final sale = await _ref.read(historyRepositoryProvider).saleById(referenceId);
        _navigateFromNotification(
          (router) => router.push(Routes.historyPenjualanDetail, extra: sale),
        );
      } catch (e) {
        debugPrint('FCM deep-link penjualan gagal: $e');
        _navigateFromNotification(
          (router) => router.push(Routes.notifications),
        );
      }
      return;
    }

    _navigateFromNotification((router) => router.push(Routes.notifications));
  }
}
