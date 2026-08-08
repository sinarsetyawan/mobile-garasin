import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/models.dart';
import '../../features/antrian/antrian_list_screen.dart';
import '../../features/antrian/antrian_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/booking/booking_create_screen.dart';
import '../../features/booking/booking_list_screen.dart';
import '../../features/cabang/cabang_info_screen.dart';
import '../../features/cabang/detail_cabang.dart';
import '../../features/feedback/feedback_create_screen.dart';
import '../../features/feedback/feedback_detail_screen.dart';
import '../../features/history/history_penjualan_detail_screen.dart';
import '../../features/history/history_penjualan_screen.dart';
import '../../features/history/history_service_detail_screen.dart';
import '../../features/history/history_service_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/notification/notification_screen.dart';
import '../../features/profile/change_password_screen.dart';
import '../../features/profile/membership_screen.dart';
import '../../features/profile/my_vehicles_screen.dart';
import '../../features/profile/profile_detail_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/settings_screen.dart';
import '../../features/promo/promo_list_screen.dart';
import '../../features/reminder/reminder_screen.dart';
import '../../features/shell/main_shell.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/tenant/tenant_selection_screen.dart';
import 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// App router. Top-level entry/auth routes + a StatefulShellRoute for the
/// 5 bottom-nav tabs so each tab keeps its own navigation stack.
final appRouter = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: Routes.splash,
  routes: [
    GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
    GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
    GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
    GoRoute(
      path: Routes.forgotPassword,
      builder: (_, _) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: Routes.tenantSelection,
      builder: (_, state) => TenantSelectionScreen(
        asSwitcher: state.uri.queryParameters['switcher'] == 'true',
      ),
    ),

    // Sub-routes pushed above the shell. parentNavigatorKey keeps them on the
    // root navigator so paths like /antrian/history don't collide with the
    // /antrian shell branch (duplicate GlobalKey assertion).
    GoRoute(
      path: Routes.antrianHistory,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const AntrianHistoryScreen(),
    ),
    GoRoute(
      path: Routes.bookingCreate,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const BookingCreateScreen(),
    ),
    GoRoute(
      path: Routes.promoList,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const PromoListScreen(),
    ),
    GoRoute(
      path: Routes.notifications,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const NotificationScreen(),
    ),
    GoRoute(
      path: Routes.reminder,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const ReminderScreen(),
    ),
    GoRoute(
      path: Routes.historyService,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const HistoryServiceScreen(),
    ),
    GoRoute(
      path: Routes.historyServiceDetail,
      parentNavigatorKey: _rootKey,
      builder: (_, state) =>
          HistoryServiceDetailScreen(history: state.extra as ServiceHistory),
    ),
    GoRoute(
      path: Routes.historyPenjualan,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const HistoryPenjualanScreen(),
    ),
    GoRoute(
      path: Routes.feedbackCreate,
      parentNavigatorKey: _rootKey,
      builder: (_, state) =>
          FeedbackCreateScreen(transaksiId: state.extra as String),
    ),
    GoRoute(
      path: Routes.feedbackDetail,
      parentNavigatorKey: _rootKey,
      builder: (_, state) =>
          FeedbackDetailScreen(transaksiId: state.extra as String),
    ),
    GoRoute(
      path: Routes.historyPenjualanDetail,
      parentNavigatorKey: _rootKey,
      builder: (_, state) =>
          HistoryPenjualanDetailScreen(sale: state.extra as SaleHistory),
    ),
    GoRoute(
      path: Routes.detailCabang,
      parentNavigatorKey: _rootKey,
      builder: (_, state) =>
          DetailCabangScreen(cabang: state.extra as Bengkel),
    ),
    GoRoute(
      path: Routes.profileDetail,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const ProfileDetailScreen(),
    ),
    GoRoute(
      path: Routes.membership,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const MembershipScreen(),
    ),
    GoRoute(
      path: Routes.myVehicles,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const MyVehiclesScreen(),
    ),
    GoRoute(
      path: Routes.settings,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const SettingsScreen(),
    ),
    GoRoute(
      path: Routes.changePassword,
      parentNavigatorKey: _rootKey,
      builder: (_, _) => const ChangePasswordScreen(),
    ),

    // Bottom-nav shell.
    StatefulShellRoute.indexedStack(
      builder: (_, _, navigationShell) =>
          MainShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: Routes.bookingList,
            builder: (_, _) => const BookingListScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: Routes.antrian,
            builder: (_, _) => const AntrianScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: Routes.cabangInfo,
            builder: (_, _) => const CabangInfoScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: Routes.profile,
            builder: (_, _) => const ProfileScreen(),
          ),
        ]),
      ],
    ),
  ],
);
