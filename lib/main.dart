import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/network/api_client.dart';
import 'core/network/fcm_service.dart';
import 'core/router/app_router.dart';
import 'core/router/routes.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/gradient_header.dart';
import 'providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Seluruh layar bertumpu pada latar gelap di bagian atas (splash, login, dan
  // header bergradient), jadi ikon status bar harus terang secara default.
  SystemChrome.setSystemUIOverlayStyle(kLightStatusBar);
  await initializeDateFormatting('id_ID', null);
  // Restore any persisted JWT tokens before the first authenticated request.
  await tokenStore.hydrate();

  // Firebase init guarded: app tetap jalan (inbox tetap via API) walau kredensial
  // native belum ada (mis. GoogleService-Info.plist iOS belum dipasang).
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(fcmBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase init dilewati: $e');
  }

  runApp(const ProviderScope(child: GarasinApp()));
}

class GarasinApp extends ConsumerStatefulWidget {
  const GarasinApp({super.key});

  @override
  ConsumerState<GarasinApp> createState() => _GarasinAppState();
}

class _GarasinAppState extends ConsumerState<GarasinApp> {
  @override
  void initState() {
    super.initState();
    // Saat refresh token gagal, reset sesi dan kembali ke halaman login.
    onSessionExpired = () {
      ref.read(sessionProvider.notifier).expireSession();
      appRouter.go(Routes.login);
    };
  }

  @override
  void dispose() {
    onSessionExpired = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'GARASIN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      routerConfig: appRouter,
      builder: (context, child) {
        // Batasi skala font sistem supaya layout dengan ukuran tetap (chip,
        // bottom nav, dll) tidak pecah saat pengguna memperbesar accessibility
        // font size di luar skala wajar.
        final mediaQuery = MediaQuery.of(context);
        final clamped = mediaQuery.textScaler.clamp(
          minScaleFactor: 1.0,
          maxScaleFactor: 1.3,
        );
        return MediaQuery(
          data: mediaQuery.copyWith(textScaler: clamped),
          child: child!,
        );
      },
    );
  }
}
