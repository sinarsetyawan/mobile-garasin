import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/biometric_service.dart';
import '../core/network/api_client.dart';
import '../data/models/models.dart';
import '../data/repositories/api_antrian_repository.dart';
import '../data/repositories/api_auth_repository.dart';
import '../data/repositories/api_booking_repository.dart';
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
final vehicleRepositoryProvider =
    Provider<VehicleRepository>((ref) => MockVehicleRepository());
final bookingRepositoryProvider =
    Provider<BookingRepository>((ref) => ApiBookingRepository(ref.watch(dioProvider)));
final antrianRepositoryProvider =
    Provider<AntrianRepository>((ref) => ApiAntrianRepository(ref.watch(dioProvider)));
final historyRepositoryProvider =
    Provider<HistoryRepository>((ref) => MockHistoryRepository());
final reminderRepositoryProvider =
    Provider<ReminderRepository>((ref) => MockReminderRepository());
final notificationRepositoryProvider =
    Provider<NotificationRepository>((ref) => MockNotificationRepository());
final promoRepositoryProvider =
    Provider<PromoRepository>((ref) => MockPromoRepository());
final chatRepositoryProvider =
    Provider<ChatRepository>((ref) => MockChatRepository());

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
  BiometricService get _biometric => ref.read(biometricServiceProvider);

  Future<LoginResult> login(String identifier, String password) async {
    final result = await _authRepo.login(identifier, password);
    state = state.copyWith(
      customer: result.customer,
      tenants: result.tenantOptions,
      activeTenant:
          result.requiresTenantSelection ? null : result.tenantOptions.firstOrNull,
    );
    return result;
  }

  Future<void> selectTenant(Tenant tenant) async {
    final active = await _authRepo.selectTenant(tenant.id);
    state = state.copyWith(activeTenant: active);
  }

  Future<void> logout() async {
    await _authRepo.logout();
    await _biometric.clearCredentials();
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

final vehiclesProvider = FutureProvider<List<Vehicle>>(
    (ref) => ref.watch(vehicleRepositoryProvider).list());

final bookingsProvider = FutureProvider<List<Booking>>((ref) {
  // Re-fetch whenever the active tenant changes so the list is never stale.
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(bookingRepositoryProvider).list();
});

final bengkelProvider = FutureProvider<List<Bengkel>>((ref) {
  // Cabang are scoped to the active tenant; refetch on tenant switch.
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(bookingRepositoryProvider).bengkel();
});

final antrianProvider = FutureProvider<Antrian?>((ref) {
  ref.watch(sessionProvider.select((s) => s.activeTenant?.id));
  return ref.watch(antrianRepositoryProvider).current();
});

final serviceHistoryProvider = FutureProvider<List<ServiceHistory>>(
    (ref) => ref.watch(historyRepositoryProvider).services());

final saleHistoryProvider = FutureProvider<List<SaleHistory>>(
    (ref) => ref.watch(historyRepositoryProvider).sales());

final remindersProvider = FutureProvider<List<Reminder>>(
    (ref) => ref.watch(reminderRepositoryProvider).list());

final notificationsProvider = FutureProvider<List<NotificationItem>>(
    (ref) => ref.watch(notificationRepositoryProvider).list());

final promosProvider = FutureProvider<List<Promo>>(
    (ref) => ref.watch(promoRepositoryProvider).list());

final chatThreadsProvider = FutureProvider<List<ChatThread>>(
    (ref) => ref.watch(chatRepositoryProvider).threads());
