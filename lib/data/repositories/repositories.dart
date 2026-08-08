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
  Future<void> resetPasswordWithOtp(String email, String otp, String newPassword);
  Future<void> changePassword(String oldPassword, String newPassword);
  Future<List<Tenant>> myTenants();

  /// Pilih / ganti perusahaan aktif. Menerbitkan ulang token dengan
  /// `perusahaan_id` terpilih dan mengembalikan tenant aktif yang baru.
  Future<Tenant> selectTenant(String perusahaanId);

  Future<void> logout();

  /// Fetches the logged-in customer's profile fresh from `/api/auth/profile`.
  Future<Customer> getProfile();

  /// Rebuilds session state from persisted tokens via `/api/auth/profile`.
  /// Returns null when no access token is stored or the request fails.
  Future<LoginResult?> fetchStoredSession();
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
  Future<void> resetPasswordWithOtp(
          String email, String otp, String newPassword) async =>
      Future.delayed(_delay);

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async =>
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

  @override
  Future<Customer> getProfile() async {
    await Future.delayed(_delay);
    return MockData.customer;
  }

  @override
  Future<LoginResult?> fetchStoredSession() async {
    await Future.delayed(_delay);
    return LoginResult(
      customer: MockData.customer,
      requiresTenantSelection: MockData.tenants.length > 1,
      tenantOptions: MockData.tenants,
    );
  }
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

  /// Semua cabang lintas tenant, diurutkan dari yang terdekat ke [lat]/[lng].
  Future<List<Bengkel>> bengkelNearby(double lat, double lng);

  /// Jadwal operasional harian (Senin–Minggu) sebuah cabang.
  Future<List<JadwalOperasional>> operasional(String cabangId);

  /// Tanggal libur khusus sebuah cabang.
  Future<List<LiburKhusus>> liburKhusus(String cabangId);

  /// Layanan cabang yang dipublish untuk booking online (paginated).
  Future<PublishedLayananPage> fetchPublishedLayanan(
    String cabangId, {
    int page = 1,
    int limit = 20,
    String? query,
  });

  /// Creates a booking at [cabangId] for the given service [tanggal].
  Future<Booking> create(
    String cabangId,
    DateTime tanggal, {
    String? keluhan,
    List<String>? layananIds,
  });

  Future<void> cancel(String id);

  /// Checks the customer in at the bengkel (BOOKED → CHECKIN). [kodeCabang] is
  /// the cabang code scanned from the QR at the bengkel; the backend verifies it
  /// matches the booking. [lat]/[lng] are the customer's GPS coordinates, used by
  /// the backend to enforce the branch check-in radius (geofence). Returns the
  /// updated booking, which now carries the assigned queue number.
  Future<Booking> checkIn(String id, String kodeCabang, {double? lat, double? lng});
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
  Future<List<ServiceHistory>> services({String? q, DateTime? start, DateTime? end});
  Future<List<SaleHistory>> sales({String? q, DateTime? start, DateTime? end});
  Future<ServiceHistory> serviceById(String id);
  Future<SaleHistory> saleById(String id);
}

class MockHistoryRepository implements HistoryRepository {
  @override
  Future<List<ServiceHistory>> services({String? q, DateTime? start, DateTime? end}) async {
    await Future.delayed(_delay);
    return MockData.serviceHistory;
  }

  @override
  Future<List<SaleHistory>> sales({String? q, DateTime? start, DateTime? end}) async {
    await Future.delayed(_delay);
    return MockData.saleHistory;
  }

  @override
  Future<ServiceHistory> serviceById(String id) async {
    await Future.delayed(_delay);
    return MockData.serviceHistory.firstWhere((e) => e.id == id,
        orElse: () => MockData.serviceHistory.first);
  }

  @override
  Future<SaleHistory> saleById(String id) async {
    await Future.delayed(_delay);
    return MockData.saleHistory.firstWhere((e) => e.id == id,
        orElse: () => MockData.saleHistory.first);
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
  /// One server-paginated page of notifications (newest first).
  Future<NotificationPage> list({int page = 1, int limit = 10});
  Future<int> unreadCount();
  Future<void> markRead(String id);
}

// ---------------------------------------------------------------------------
// Promo
// ---------------------------------------------------------------------------

abstract class PromoRepository {
  /// One server-paginated page of active promos. [cabangId] narrows to promos
  /// for that cabang plus promos that apply to all cabang; null = all.
  Future<PromoPage> list({
    String? cabangId,
    String? search,
    int page = 1,
    int limit = 10,
  });
}

// ---------------------------------------------------------------------------
// Feedback
// ---------------------------------------------------------------------------

/// Aspek layanan yang dinilai pelanggan (kode → label). Mirror konstanta
/// FeedbackKategori di backend Java/Go.
const feedbackKategori = <String, String>{
  'PELAYANAN_KASIR': 'Pelayanan kasir',
  'KECEPATAN_SERVIS': 'Kecepatan servis',
  'KERAMAHAN_MEKANIK': 'Keramahan mekanik',
  'KEBERSIHAN_BENGKEL': 'Kebersihan bengkel',
};

abstract class FeedbackRepository {
  /// Kirim feedback untuk sebuah transaksi selesai. [ratings] memetakan tiap
  /// kode kategori ke rating 1–5; seluruh aspek wajib dinilai.
  Future<void> submit({
    required String transaksiId,
    required Map<String, int> ratings,
    String? komentar,
  });

  /// Apakah transaksi sudah pernah difeedback.
  Future<bool> exists(String transaksiId);

  /// Hasil feedback pelanggan untuk sebuah transaksi (rating tiap aspek,
  /// komentar, status, balasan cabang). `null` bila belum ada feedback.
  Future<FeedbackResult?> getByTransaksi(String transaksiId);
}
