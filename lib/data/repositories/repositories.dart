import '../models/models.dart';
import '../mock/mock_data.dart';

// Abstract repository interfaces + in-memory mock implementations.
//
// Swapping to a live customer API later = provide an `Api*Repository`
// implementation and override the provider in providers/app_providers.dart.

const _delay = Duration(milliseconds: 600);

// ---------------------------------------------------------------------------
// Auth & tenant
// ---------------------------------------------------------------------------

/// Result of a login attempt — mirrors AuthController login response shape.
class LoginResult {
  final Customer customer;
  final bool requiresTenantSelection;
  final List<Tenant> tenantOptions;

  const LoginResult({
    required this.customer,
    required this.requiresTenantSelection,
    required this.tenantOptions,
  });
}

abstract class AuthRepository {
  Future<LoginResult> login(String identifier, String password);
  Future<Customer> register(
      String nama, String email, String noHp, String password, String kodeLangganan);
  Future<void> forgotPassword(String email);
  Future<List<Tenant>> myTenants();

  /// Pilih / ganti perusahaan aktif. Menerbitkan ulang token dengan
  /// `perusahaan_id` terpilih dan mengembalikan tenant aktif yang baru.
  Future<Tenant> selectTenant(String perusahaanId);

  Future<void> logout();
}

class MockAuthRepository implements AuthRepository {
  @override
  Future<LoginResult> login(String identifier, String password) async {
    await Future.delayed(_delay);
    return LoginResult(
      customer: MockData.customer,
      requiresTenantSelection: MockData.tenants.length > 1,
      tenantOptions: MockData.tenants,
    );
  }

  @override
  Future<Customer> register(String nama, String email, String noHp,
      String password, String kodeLangganan) async {
    await Future.delayed(_delay);
    return Customer(id: 'new', nama: nama, email: email, noHp: noHp);
  }

  @override
  Future<void> forgotPassword(String email) async =>
      Future.delayed(_delay);

  @override
  Future<List<Tenant>> myTenants() async {
    await Future.delayed(_delay);
    return MockData.tenants;
  }

  @override
  Future<Tenant> selectTenant(String perusahaanId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.tenants.firstWhere(
      (t) => t.id == perusahaanId,
      orElse: () => MockData.tenants.first,
    );
  }

  @override
  Future<void> logout() async => Future.delayed(const Duration(milliseconds: 200));
}

// ---------------------------------------------------------------------------
// Vehicles
// ---------------------------------------------------------------------------

abstract class VehicleRepository {
  Future<List<Vehicle>> list();
}

class MockVehicleRepository implements VehicleRepository {
  @override
  Future<List<Vehicle>> list() async {
    await Future.delayed(_delay);
    return MockData.vehicles;
  }
}

// ---------------------------------------------------------------------------
// Booking
// ---------------------------------------------------------------------------

abstract class BookingRepository {
  /// One page of bookings for the logged-in customer, filtered by status group
  /// ([status] is `active` or `history`).
  Future<BookingPage> list({
    required String status,
    int page,
    int limit,
  });

  /// Bengkel (cabang) the customer can book at.
  Future<List<Bengkel>> bengkel();

  /// Creates a booking at [cabangId] for the given service [tanggal].
  Future<Booking> create(String cabangId, DateTime tanggal);

  Future<void> cancel(String id);

  /// Checks the customer in at the bengkel (BOOKED → CHECKIN). [kodeCabang] is
  /// the cabang code scanned from the QR at the bengkel; the backend verifies it
  /// matches the booking. Returns the updated booking, which now carries the
  /// assigned queue number.
  Future<Booking> checkIn(String id, String kodeCabang);
}

// ---------------------------------------------------------------------------
// Antrian
// ---------------------------------------------------------------------------

abstract class AntrianRepository {
  Future<Antrian?> current();

  /// Riwayat antrian (status terminal), maksimal 7 data terbaru, tanpa paging.
  Future<List<Antrian>> history();
}

class MockAntrianRepository implements AntrianRepository {
  @override
  Future<Antrian?> current() async {
    await Future.delayed(_delay);
    return MockData.antrian;
  }

  @override
  Future<List<Antrian>> history() async {
    await Future.delayed(_delay);
    return [MockData.antrian];
  }
}

// ---------------------------------------------------------------------------
// History
// ---------------------------------------------------------------------------

abstract class HistoryRepository {
  Future<List<ServiceHistory>> services();
  Future<List<SaleHistory>> sales();
}

class MockHistoryRepository implements HistoryRepository {
  @override
  Future<List<ServiceHistory>> services() async {
    await Future.delayed(_delay);
    return MockData.serviceHistory;
  }

  @override
  Future<List<SaleHistory>> sales() async {
    await Future.delayed(_delay);
    return MockData.saleHistory;
  }
}

// ---------------------------------------------------------------------------
// Reminder
// ---------------------------------------------------------------------------

abstract class ReminderRepository {
  Future<List<Reminder>> list();

  /// Tandai reminder selesai (barang sudah diganti) → status DONE.
  Future<void> markDone(String id);

  /// Abaikan reminder (ditangani di luar bengkel) → status DISMISS.
  Future<void> dismiss(String id);
}

class MockReminderRepository implements ReminderRepository {
  @override
  Future<List<Reminder>> list() async {
    await Future.delayed(_delay);
    return MockData.reminders;
  }

  @override
  Future<void> markDone(String id) async {
    await Future.delayed(_delay);
  }

  @override
  Future<void> dismiss(String id) async {
    await Future.delayed(_delay);
  }
}

// ---------------------------------------------------------------------------
// Notifications
// ---------------------------------------------------------------------------

abstract class NotificationRepository {
  Future<List<NotificationItem>> list();
}

class MockNotificationRepository implements NotificationRepository {
  @override
  Future<List<NotificationItem>> list() async {
    await Future.delayed(_delay);
    return MockData.notifications;
  }
}

// ---------------------------------------------------------------------------
// Promo
// ---------------------------------------------------------------------------

abstract class PromoRepository {
  Future<List<Promo>> list();
}

class MockPromoRepository implements PromoRepository {
  @override
  Future<List<Promo>> list() async {
    await Future.delayed(_delay);
    return MockData.promos;
  }
}

// ---------------------------------------------------------------------------
// Chat
// ---------------------------------------------------------------------------

abstract class ChatRepository {
  Future<List<ChatThread>> threads();
  Future<ChatThread?> thread(String id);
  Future<ChatMessage> send(String threadId, String text);
}

class MockChatRepository implements ChatRepository {
  @override
  Future<List<ChatThread>> threads() async {
    await Future.delayed(_delay);
    return MockData.chats;
  }

  @override
  Future<ChatThread?> thread(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.chats.where((c) => c.id == id).firstOrNull;
  }

  @override
  Future<ChatMessage> send(String threadId, String text) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return ChatMessage(
      id: 'm${DateTime.now().millisecondsSinceEpoch}',
      sender: ChatSender.customer,
      content: text,
      time: DateTime.now(),
    );
  }
}
