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
  Future<List<Booking>> list();
  Future<List<Layanan>> services();
  Future<List<String>> availableTimes(DateTime date);
  Future<Booking> create(Booking booking);
  Future<void> cancel(String id);
}

class MockBookingRepository implements BookingRepository {
  @override
  Future<List<Booking>> list() async {
    await Future.delayed(_delay);
    return List.unmodifiable(MockData.bookings);
  }

  @override
  Future<List<Layanan>> services() async {
    await Future.delayed(_delay);
    return MockData.layanan;
  }

  @override
  Future<List<String>> availableTimes(DateTime date) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return MockData.jamTersedia;
  }

  @override
  Future<Booking> create(Booking booking) async {
    await Future.delayed(_delay);
    MockData.bookings = [booking, ...MockData.bookings];
    return booking;
  }

  @override
  Future<void> cancel(String id) async {
    await Future.delayed(_delay);
    MockData.bookings = MockData.bookings
        .map((b) => b.id == id
            ? Booking(
                id: b.id,
                tenantNama: b.tenantNama,
                vehicle: b.vehicle,
                layanan: b.layanan,
                tanggal: b.tanggal,
                jam: b.jam,
                status: BookingStatus.dibatalkan,
                nomorAntrian: b.nomorAntrian,
              )
            : b)
        .toList();
  }
}

// ---------------------------------------------------------------------------
// Antrian
// ---------------------------------------------------------------------------

abstract class AntrianRepository {
  Future<Antrian?> current();
}

class MockAntrianRepository implements AntrianRepository {
  @override
  Future<Antrian?> current() async {
    await Future.delayed(_delay);
    return MockData.antrian;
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
}

class MockReminderRepository implements ReminderRepository {
  @override
  Future<List<Reminder>> list() async {
    await Future.delayed(_delay);
    return MockData.reminders;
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
