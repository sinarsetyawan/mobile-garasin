import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/biometric_service.dart';
import '../core/network/api_client.dart';
import '../core/network/fcm_service.dart';
import '../core/utils/auth_utils.dart';
import '../core/utils/location_helper.dart';
import '../data/models/models.dart';
import '../data/repositories/api_antrian_repository.dart';
import '../data/repositories/api_auth_repository.dart';
import '../data/repositories/api_booking_repository.dart';
import '../data/repositories/api_history_repository.dart';
import '../data/repositories/api_feedback_repository.dart';
import '../data/repositories/api_notification_repository.dart';
import '../data/repositories/api_promo_repository.dart';
import '../data/repositories/api_reminder_repository.dart';
import '../data/repositories/api_vehicle_repository.dart';
import '../data/repositories/repositories.dart';

// ---------------------------------------------------------------------------
// Repository providers — swap the Mock* impl for an Api* impl to go live.
// ---------------------------------------------------------------------------

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ApiAuthRepository(
    ref.watch(dioProvider),
    ref.watch(tokenStoreProvider),
  ),
);
final vehicleRepositoryProvider = Provider<VehicleRepository>(
  (ref) => ApiVehicleRepository(ref.watch(dioProvider)),
);
final bookingRepositoryProvider =
    Provider<BookingRepository>((ref) => ApiBookingRepository(ref.watch(dioProvider)));
final antrianRepositoryProvider =
    Provider<AntrianRepository>((ref) => ApiAntrianRepository(ref.watch(dioProvider)));
final historyRepositoryProvider =
    Provider<HistoryRepository>((ref) => ApiHistoryRepository(ref.watch(dioProvider)));
final reminderRepositoryProvider =
    Provider<ReminderRepository>((ref) => ApiReminderRepository(ref.watch(dioProvider)));
final notificationRepositoryProvider =
    Provider<NotificationRepository>((ref) => ApiNotificationRepository(ref.watch(dioProvider)));
final fcmServiceProvider =
    Provider<FcmService>((ref) => FcmService(ref.watch(dioProvider), ref));
final promoRepositoryProvider =
    Provider<PromoRepository>((ref) => ApiPromoRepository(ref.watch(dioProvider)));
final feedbackRepositoryProvider =
    Provider<FeedbackRepository>((ref) => ApiFeedbackRepository(ref.watch(dioProvider)));

/// Hasil feedback pelanggan untuk sebuah transaksi (null bila belum ada).
final feedbackDetailProvider =
    FutureProvider.family<FeedbackResult?, String>((ref, transaksiId) =>
        ref.watch(feedbackRepositoryProvider).getByTransaksi(transaksiId));

/// Biometric (fingerprint / Face ID) auth + encrypted credential storage.
final biometricServiceProvider =
    Provider<BiometricService>((ref) => BiometricService());

// ---------------------------------------------------------------------------
// Session state
// ---------------------------------------------------------------------------

/// Holds current logged-in customer + active tenant.
class SessionState {
  final Customer? customer;
  final Tenant? activeTenant;
  final List<Tenant> tenants;

  const SessionState({this.customer, this.activeTenant, this.tenants = const []});

  bool get isLoggedIn => customer != null;
  bool get hasActiveTenant => activeTenant != null;

  SessionState copyWith({
    Customer? customer,
    Tenant? activeTenant,
    List<Tenant>? tenants,
  }) {
    return SessionState(
      customer: customer ?? this.customer,
      activeTenant: activeTenant ?? this.activeTenant,
      tenants: tenants ?? this.tenants,
    );
  }
}

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() => const SessionState();

  AuthRepository get _authRepo => ref.read(authRepositoryProvider);

  Future<LoginResult> login(String identifier, String password) async {
    final result = await _authRepo.login(identifier, password);

    Tenant? activeTenant =
        result.requiresTenantSelection ? null : result.tenantOptions.firstOrNull;

    if (result.requiresTenantSelection) {
      // Auto-select bengkel yang sama dengan login terakhir (bila masih jadi
      // salah satu membership), jadi user tidak perlu memilih setiap login.
      final lastId = ref.read(tokenStoreProvider).lastTenantId;
      final remembered = lastId == null
          ? null
          : result.tenantOptions.where((t) => t.id == lastId).firstOrNull;
      if (remembered != null) {
        activeTenant = await _authRepo.selectTenant(remembered.id);
      }
    }

    state = state.copyWith(
      customer: result.customer,
      tenants: result.tenantOptions,
      activeTenant: activeTenant,
    );
    // Daftarkan FCM device token + pasang listener (best-effort, tidak memblok login).
    final fcm = ref.read(fcmServiceProvider);
    unawaited(fcm.initListeners());
    unawaited(fcm.registerToken());
    return result;
  }

  Future<void> selectTenant(Tenant tenant) async {
    final active = await _authRepo.selectTenant(tenant.id);
    ref.read(tokenStoreProvider).setLastTenantId(active.id);
    state = state.copyWith(activeTenant: active);
  }

  /// Rebuilds in-memory session from persisted JWT on cold start.
  /// Returns true when the user is logged in again (with or without tenant).
  Future<bool> tryRestoreSession() async {
    final tokenStore = ref.read(tokenStoreProvider);
    if (tokenStore.accessToken == null || tokenStore.accessToken!.isEmpty) {
      return false;
    }

    try {
      final result = await _authRepo.fetchStoredSession();
      if (result == null) return false;

      final tenants = result.tenantOptions;
      Tenant? activeTenant;

      if (tenants.length == 1) {
        activeTenant = await _authRepo.selectTenant(tenants.first.id);
        tokenStore.setLastTenantId(activeTenant.id);
      } else if (tenants.length > 1) {
        final jwtTenantId =
            perusahaanIdFromAccessToken(tokenStore.accessToken);
        final rememberedId = jwtTenantId ?? tokenStore.lastTenantId;
        final remembered = rememberedId == null
            ? null
            : tenants.where((t) => t.id == rememberedId).firstOrNull;

        if (remembered != null) {
          if (jwtTenantId == null) {
            activeTenant = await _authRepo.selectTenant(remembered.id);
          } else {
            activeTenant = remembered;
          }
          tokenStore.setLastTenantId(activeTenant.id);
        }
      }

      state = state.copyWith(
        customer: result.customer,
        tenants: tenants,
        activeTenant: activeTenant,
      );

      final fcm = ref.read(fcmServiceProvider);
      unawaited(fcm.initListeners());
      unawaited(fcm.registerToken());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    // Hapus device token di backend dulu (DELETE butuh JWT yang masih aktif).
    await ref.read(fcmServiceProvider).clearToken();
    await _authRepo.logout();
    // Kredensial biometrik sengaja dibiarkan (sama seperti expireSession) agar
    // user bisa login ulang lewat sidik jari / Face ID; vault tetap terproteksi OS.
    state = const SessionState();
  }

  /// Mereset sesi lokal tanpa memanggil backend. Dipakai saat token benar-benar
  /// kadaluarsa (refresh gagal); token sudah dibersihkan oleh interceptor. Kredensial
  /// biometrik sengaja dibiarkan agar user bisa login ulang lewat sidik jari / Face ID.
  void expireSession() {
    state = const SessionState();
  }

  void updateProfile(Customer customer) {
    state = state.copyWith(customer: customer);
  }
}

final sessionProvider =
    NotifierProvider<SessionNotifier, SessionState>(SessionNotifier.new);

// ---------------------------------------------------------------------------
// Async data providers (read by screens)
// ---------------------------------------------------------------------------

final vehiclesProvider = FutureProvider<List<Vehicle>>((ref) {
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(vehicleRepositoryProvider).list();
});

/// Fresh profile of the logged-in customer (incl. status, createdAt,
/// lastLoginAt) fetched from `/api/auth/profile`. Refetched on account switch.
final profileProvider = FutureProvider<Customer>((ref) {
  ref.watch(sessionProvider.select((s) => s.customer?.id));
  return ref.watch(authRepositoryProvider).getProfile();
});

/// The two booking tabs, each backed by its own server-paginated list.
enum BookingGroup { aktif, riwayat }

extension on BookingGroup {
  String get apiStatus => this == BookingGroup.riwayat ? 'history' : 'active';
}

/// Paginated state for one booking tab.
class BookingListState {
  final List<Booking> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;

  const BookingListState({
    this.items = const [],
    this.page = 0,
    this.hasMore = true,
    this.loadingMore = false,
  });

  BookingListState copyWith({
    List<Booking>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
  }) =>
      BookingListState(
        items: items ?? this.items,
        page: page ?? this.page,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
      );
}

/// Loads bookings for one [BookingGroup] a 10-item page at a time.
/// The [AsyncValue] surfaces the first page (loading/error/empty); [loadMore]
/// appends subsequent pages and [refresh] reloads from page 1. Concrete
/// subclasses fix the [group] (Riverpod 3 manual notifiers can't read a family
/// argument without code-gen, so we use one subclass per tab).
abstract class BookingListNotifier extends AsyncNotifier<BookingListState> {
  static const _limit = 10;

  BookingGroup get group;

  @override
  Future<BookingListState> build() async {
    // Re-fetch whenever the active tenant changes so the list is never stale.
    ref.listen(
      sessionProvider.select((s) => s.activeTenant?.id),
      (_, _) => ref.invalidateSelf(),
    );
    final page = await ref
        .read(bookingRepositoryProvider)
        .list(status: group.apiStatus, page: 1, limit: _limit);
    return BookingListState(
      items: page.items,
      page: page.page,
      hasMore: page.hasMore,
    );
  }

  /// Reloads from the first page.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Appends the next page if there is one and a load isn't already running.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final next = await ref.read(bookingRepositoryProvider).list(
            status: group.apiStatus,
            page: current.page + 1,
            limit: _limit,
          );
      state = AsyncData(current.copyWith(
        items: [...current.items, ...next.items],
        page: next.page,
        hasMore: next.hasMore,
        loadingMore: false,
      ));
    } catch (_) {
      state = AsyncData(current.copyWith(loadingMore: false));
    }
  }
}

class _AktifBookingNotifier extends BookingListNotifier {
  @override
  BookingGroup get group => BookingGroup.aktif;
}

class _RiwayatBookingNotifier extends BookingListNotifier {
  @override
  BookingGroup get group => BookingGroup.riwayat;
}

final _aktifBookingProvider =
    AsyncNotifierProvider<BookingListNotifier, BookingListState>(
        _AktifBookingNotifier.new);
final _riwayatBookingProvider =
    AsyncNotifierProvider<BookingListNotifier, BookingListState>(
        _RiwayatBookingNotifier.new);

/// Resolves the paginated provider for a given booking tab.
AsyncNotifierProvider<BookingListNotifier, BookingListState> bookingListProvider(
        BookingGroup group) =>
    group == BookingGroup.aktif ? _aktifBookingProvider : _riwayatBookingProvider;

final bengkelProvider = FutureProvider<List<Bengkel>>((ref) {
  // Cabang are scoped to the active tenant; refetch on tenant switch.
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(bookingRepositoryProvider).bengkel();
});

/// Semua cabang lintas tenant, diurutkan terdekat dari lokasi GPS device.
/// Butuh posisi lebih dulu (bukan sekadar refetch), jadi pakai [AsyncNotifier]
/// (bukan [FutureProvider]) supaya ada [refresh] eksplisit untuk pull-to-refresh.
class NearbyBengkelNotifier extends AsyncNotifier<List<Bengkel>> {
  @override
  Future<List<Bengkel>> build() async {
    final pos = await currentPosition();
    return ref
        .read(bookingRepositoryProvider)
        .bengkelNearby(pos.latitude, pos.longitude);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final nearbyBengkelProvider =
    AsyncNotifierProvider<NearbyBengkelNotifier, List<Bengkel>>(
        NearbyBengkelNotifier.new);

final cabangOperasionalProvider =
    FutureProvider.family<List<JadwalOperasional>, String>((ref, cabangId) {
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(bookingRepositoryProvider).operasional(cabangId);
});

final cabangLiburProvider =
    FutureProvider.family<List<LiburKhusus>, String>((ref, cabangId) {
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(bookingRepositoryProvider).liburKhusus(cabangId);
});

final antrianProvider = FutureProvider<Antrian?>((ref) {
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(antrianRepositoryProvider).current();
});

final antrianHistoryProvider = FutureProvider<List<Antrian>>((ref) {
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(antrianRepositoryProvider).history();
});

/// Filter params for the service/sales history search + date-range UI.
typedef HistoryFilter = ({String q, DateTime? start, DateTime? end});

const kNoHistoryFilter = (q: '', start: null, end: null);

final serviceHistoryProvider =
    FutureProvider.family<List<ServiceHistory>, HistoryFilter>((ref, f) => ref
        .watch(historyRepositoryProvider)
        .services(q: f.q, start: f.start, end: f.end));

final saleHistoryProvider =
    FutureProvider.family<List<SaleHistory>, HistoryFilter>((ref, f) => ref
        .watch(historyRepositoryProvider)
        .sales(q: f.q, start: f.start, end: f.end));

final remindersProvider = FutureProvider<List<Reminder>>(
    (ref) => ref.watch(reminderRepositoryProvider).list());

// ---------------------------------------------------------------------------
// Notifications — server-paginated (10/page) + mark-read
// ---------------------------------------------------------------------------

class NotificationListState {
  final List<NotificationItem> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;

  const NotificationListState({
    this.items = const [],
    this.page = 0,
    this.hasMore = true,
    this.loadingMore = false,
  });

  NotificationListState copyWith({
    List<NotificationItem>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
  }) =>
      NotificationListState(
        items: items ?? this.items,
        page: page ?? this.page,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
      );
}

/// Loads notifications a 10-item page at a time; [loadMore] appends, [refresh]
/// reloads, [markRead] marks one read on the server and updates it in place.
class NotificationListNotifier extends AsyncNotifier<NotificationListState> {
  static const _limit = 10;

  @override
  Future<NotificationListState> build() async {
    ref.listen(
      sessionProvider.select((s) => s.activeTenant?.id),
      (_, _) => ref.invalidateSelf(),
    );
    final page = await ref
        .read(notificationRepositoryProvider)
        .list(page: 1, limit: _limit);
    return NotificationListState(
      items: page.items,
      page: page.page,
      hasMore: page.hasMore,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final next = await ref
          .read(notificationRepositoryProvider)
          .list(page: current.page + 1, limit: _limit);
      state = AsyncData(current.copyWith(
        items: [...current.items, ...next.items],
        page: next.page,
        hasMore: next.hasMore,
        loadingMore: false,
      ));
    } catch (_) {
      state = AsyncData(current.copyWith(loadingMore: false));
    }
  }

  Future<void> markRead(String id) async {
    final current = state.value;
    if (current == null) return;
    final idx = current.items.indexWhere((n) => n.id == id);
    if (idx < 0 || current.items[idx].read) return;
    // Optimistic local update + refresh the home badge.
    state = AsyncData(current.copyWith(
      items: [
        for (final n in current.items) n.id == id ? n.markedRead() : n,
      ],
    ));
    try {
      await ref.read(notificationRepositoryProvider).markRead(id);
      ref.invalidate(unreadCountProvider);
    } catch (_) {
      // Keep the optimistic state; a refresh will reconcile if it failed.
    }
  }
}

final notificationListProvider =
    AsyncNotifierProvider<NotificationListNotifier, NotificationListState>(
        NotificationListNotifier.new);

/// Unread badge count for the home header; sourced from the dedicated endpoint.
final unreadCountProvider = FutureProvider<int>((ref) {
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(notificationRepositoryProvider).unreadCount();
});

// ---------------------------------------------------------------------------
// Promo — server-paginated, filterable by cabang
// ---------------------------------------------------------------------------

/// Paginated state for the promo list, including the active cabang filter
/// (null = "Semua Cabang").
class PromoListState {
  final List<Promo> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? cabangId;

  const PromoListState({
    this.items = const [],
    this.page = 0,
    this.hasMore = true,
    this.loadingMore = false,
    this.cabangId,
  });

  PromoListState copyWith({
    List<Promo>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    Object? cabangId = _noChange,
  }) =>
      PromoListState(
        items: items ?? this.items,
        page: page ?? this.page,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        cabangId:
            cabangId == _noChange ? this.cabangId : cabangId as String?,
      );
}

const _noChange = Object();

/// Loads active promos a 10-item page at a time, filterable by cabang.
/// [setCabang] swaps the filter and reloads from page 1; [loadMore] appends the
/// next page; [refresh] reloads. Re-fetches on tenant switch.
class PromoListNotifier extends AsyncNotifier<PromoListState> {
  static const _limit = 10;
  String? _cabangId;

  @override
  Future<PromoListState> build() async {
    ref.listen(
      sessionProvider.select((s) => s.activeTenant?.id),
      (_, _) => ref.invalidateSelf(),
    );
    final page = await ref
        .read(promoRepositoryProvider)
        .list(cabangId: _cabangId, page: 1, limit: _limit);
    return PromoListState(
      items: page.items,
      page: page.page,
      hasMore: page.hasMore,
      cabangId: _cabangId,
    );
  }

  Future<void> setCabang(String? cabangId) async {
    if (_cabangId == cabangId) return;
    _cabangId = cabangId;
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final next = await ref.read(promoRepositoryProvider).list(
            cabangId: _cabangId,
            page: current.page + 1,
            limit: _limit,
          );
      state = AsyncData(current.copyWith(
        items: [...current.items, ...next.items],
        page: next.page,
        hasMore: next.hasMore,
        loadingMore: false,
      ));
    } catch (_) {
      state = AsyncData(current.copyWith(loadingMore: false));
    }
  }
}

final promoListProvider =
    AsyncNotifierProvider<PromoListNotifier, PromoListState>(
        PromoListNotifier.new);

/// First page of active promos for the home banner. Scoped to the active tenant.
final promosProvider = FutureProvider<List<Promo>>((ref) async {
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  final page = await ref.watch(promoRepositoryProvider).list(page: 1, limit: 10);
  return page.items;
});
