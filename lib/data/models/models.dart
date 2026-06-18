// Plain Dart domain models for GARASIN.
//
// Field names mirror the backend DTOs already mapped from service-mitra-bengkel
// (BookingServiceResponse, AntrianResponse, TransaksiResponse, PenjualanResponse,
// PromoResponse, PelangganResponse, etc.) so a future customer API maps 1:1.

/// Generic API envelope (matches backend `BaseResponse<T>`).
class BaseResponse<T> {
  final bool status;
  final String message;
  final T? data;

  const BaseResponse({required this.status, required this.message, this.data});
}

class Customer {
  final String id;
  final String nama;
  final String email;
  final String noHp;
  final String? fotoUrl;
  final String? alamat;

  const Customer({
    required this.id,
    required this.nama,
    required this.email,
    required this.noHp,
    this.fotoUrl,
    this.alamat,
  });
}

/// A bengkel (perusahaan/tenant) the customer is a member of.
class Tenant {
  final String id;
  final String nama;
  final String alamat;
  final String? cabang;
  final String? logoUrl;
  final String? telepon;
  final String? statusPlatform; // ACTIVE / TRIAL / dsb. dari perusahaan
  final DateTime joinedAt;
  final bool active; // membership active

  const Tenant({
    required this.id,
    required this.nama,
    required this.alamat,
    this.cabang,
    this.logoUrl,
    this.telepon,
    this.statusPlatform,
    required this.joinedAt,
    this.active = true,
  });
}

class Vehicle {
  final String id;
  final String platNomor;
  final String merk;
  final String tipe;
  final int tahun;
  final int kmTerakhir;
  final String? fotoUrl;

  const Vehicle({
    required this.id,
    required this.platNomor,
    required this.merk,
    required this.tipe,
    required this.tahun,
    required this.kmTerakhir,
    this.fotoUrl,
  });

  String get label => '$merk $tipe';
}

class Layanan {
  final String id;
  final String namaLayanan;
  final int durasiMenit;
  final double harga;

  const Layanan({
    required this.id,
    required this.namaLayanan,
    required this.durasiMenit,
    required this.harga,
  });
}

enum BookingStatus { menunggu, dikonfirmasi, diproses, selesai, dibatalkan }

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
        BookingStatus.menunggu => 'Menunggu',
        BookingStatus.dikonfirmasi => 'Dikonfirmasi',
        BookingStatus.diproses => 'Diproses',
        BookingStatus.selesai => 'Selesai',
        BookingStatus.dibatalkan => 'Dibatalkan',
      };
}

/// Maps the backend `status_booking` string (BOOKED/CHECKIN/DONE/CANCEL/NO_SHOW)
/// to the app's [BookingStatus].
BookingStatus bookingStatusFromApi(String? raw) => switch (raw) {
      'BOOKED' => BookingStatus.menunggu,
      'CHECKIN' => BookingStatus.diproses,
      'DONE' => BookingStatus.selesai,
      'CANCEL' => BookingStatus.dibatalkan,
      'NO_SHOW' => BookingStatus.dibatalkan,
      _ => BookingStatus.menunggu,
    };

/// A bengkel (cabang) the customer can book at.
class Bengkel {
  final String id;
  final String kodeCabang;
  final String namaCabang;
  final String alamat;
  final String? telepon;

  const Bengkel({
    required this.id,
    required this.kodeCabang,
    required this.namaCabang,
    required this.alamat,
    this.telepon,
  });

  factory Bengkel.fromJson(Map<String, dynamic> json) => Bengkel(
        id: '${json['id'] ?? ''}',
        kodeCabang: (json['kodeCabang'] ?? '') as String,
        namaCabang: (json['namaCabang'] ?? '') as String,
        alamat: (json['alamat'] ?? '') as String,
        telepon: (json['telepon'] as String?)?.isEmpty ?? true
            ? null
            : json['telepon'] as String,
      );
}

class Booking {
  final String id;
  final String bengkelNama;
  final String? kodeCabang;
  final String? bengkelAlamat;
  final String? namaPerusahaan;
  final DateTime tanggal;
  final BookingStatus status;
  final String channel;
  final DateTime? createdAt;
  final String? nomorAntrian;

  const Booking({
    required this.id,
    required this.bengkelNama,
    this.kodeCabang,
    this.bengkelAlamat,
    this.namaPerusahaan,
    required this.tanggal,
    required this.status,
    this.channel = 'ONLINE',
    this.createdAt,
    this.nomorAntrian,
  });

  /// Human label for the booking channel (ONLINE / WALK_IN / FRONTDESK).
  String get channelLabel => switch (channel.toUpperCase()) {
        'ONLINE' => 'Online',
        'WALK_IN' => 'Walk-in',
        'FRONTDESK' => 'Frontdesk',
        _ => channel,
      };

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
        id: '${json['id'] ?? ''}',
        bengkelNama: (json['namaCabang'] ?? '') as String,
        kodeCabang: (json['kodeCabang'] as String?)?.isEmpty ?? true
            ? null
            : json['kodeCabang'] as String,
        bengkelAlamat: (json['alamatCabang'] as String?)?.isEmpty ?? true
            ? null
            : json['alamatCabang'] as String,
        namaPerusahaan: (json['namaPerusahaan'] as String?)?.isEmpty ?? true
            ? null
            : json['namaPerusahaan'] as String,
        tanggal:
            DateTime.tryParse('${json['tanggalBooking'] ?? ''}')?.toLocal() ??
                DateTime.now(),
        status: bookingStatusFromApi(json['statusBooking'] as String?),
        channel: (json['channelBooking'] as String?)?.isEmpty ?? true
            ? 'ONLINE'
            : json['channelBooking'] as String,
        createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}')?.toLocal(),
        nomorAntrian: (json['nomorAntrian'] as String?)?.isEmpty ?? true
            ? null
            : json['nomorAntrian'] as String,
      );
}

/// One page of bookings returned by the paginated `/api/booking` endpoint.
class BookingPage {
  final List<Booking> items;
  final int page;
  final bool hasMore;

  const BookingPage({
    required this.items,
    required this.page,
    required this.hasMore,
  });
}

/// Live queue progress stages.
enum AntrianStage { menunggu, pemeriksaan, pengerjaan, qualityControl, selesai }

extension AntrianStageX on AntrianStage {
  String get label => switch (this) {
        AntrianStage.menunggu => 'Menunggu',
        AntrianStage.pemeriksaan => 'Pemeriksaan',
        AntrianStage.pengerjaan => 'Pengerjaan',
        AntrianStage.qualityControl => 'Quality Control',
        AntrianStage.selesai => 'Selesai',
      };
}

class Antrian {
  final String id;
  final String nomorAntrian;
  final String tenantNama;
  final AntrianStage stage;
  final int posisi; // antrian di depan
  final int estimasiMenit;

  const Antrian({
    required this.id,
    required this.nomorAntrian,
    required this.tenantNama,
    required this.stage,
    required this.posisi,
    required this.estimasiMenit,
  });
}

class ServiceItem {
  final String nama;
  final double harga;
  final int qty;
  final bool isSparepart;

  const ServiceItem({
    required this.nama,
    required this.harga,
    this.qty = 1,
    this.isSparepart = false,
  });

  double get subtotal => harga * qty;
}

class ServiceHistory {
  final String id;
  final String kodeTransaksi;
  final DateTime tanggal;
  final String tenantNama;
  final Vehicle vehicle;
  final String mekanik;
  final int kmServis;
  final List<ServiceItem> jasa;
  final List<ServiceItem> sparepart;
  final double total;
  final BookingStatus status;
  final List<String> fotoUrls;

  const ServiceHistory({
    required this.id,
    required this.kodeTransaksi,
    required this.tanggal,
    required this.tenantNama,
    required this.vehicle,
    required this.mekanik,
    required this.kmServis,
    required this.jasa,
    required this.sparepart,
    required this.total,
    required this.status,
    this.fotoUrls = const [],
  });
}

class SaleItem {
  final String nama;
  final int qty;
  final double harga;

  const SaleItem({required this.nama, required this.qty, required this.harga});

  double get total => qty * harga;
}

class SaleHistory {
  final String id;
  final String noFaktur;
  final DateTime tanggal;
  final String tenantNama;
  final List<SaleItem> items;
  final double total;

  const SaleHistory({
    required this.id,
    required this.noFaktur,
    required this.tanggal,
    required this.tenantNama,
    required this.items,
    required this.total,
  });
}

enum ReminderStatus { aman, segera, terlambat }

extension ReminderStatusX on ReminderStatus {
  String get label => switch (this) {
        ReminderStatus.aman => 'Aman',
        ReminderStatus.segera => 'Segera Service',
        ReminderStatus.terlambat => 'Terlambat Service',
      };
}

class Reminder {
  final String id;
  final Vehicle vehicle;
  final int kmTerakhir;
  final DateTime jadwalBerikutnya;
  final ReminderStatus status;
  final String catatan;

  const Reminder({
    required this.id,
    required this.vehicle,
    required this.kmTerakhir,
    required this.jadwalBerikutnya,
    required this.status,
    required this.catatan,
  });
}

enum NotifCategory { booking, service, reminder, promo, pembayaran }

extension NotifCategoryX on NotifCategory {
  String get label => switch (this) {
        NotifCategory.booking => 'Booking',
        NotifCategory.service => 'Service',
        NotifCategory.reminder => 'Reminder',
        NotifCategory.promo => 'Promo',
        NotifCategory.pembayaran => 'Pembayaran',
      };
}

class NotificationItem {
  final String id;
  final NotifCategory category;
  final String title;
  final String body;
  final DateTime time;
  final bool read;

  const NotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.time,
    this.read = false,
  });
}

class Promo {
  final String id;
  final String kode;
  final String nama;
  final String deskripsi;
  final DateTime mulai;
  final DateTime selesai;

  const Promo({
    required this.id,
    required this.kode,
    required this.nama,
    required this.deskripsi,
    required this.mulai,
    required this.selesai,
  });
}

enum ChatSender { customer, bengkel }

enum ChatType { text, image, file }

class ChatMessage {
  final String id;
  final ChatSender sender;
  final ChatType type;
  final String content; // text body, image url, or file name
  final DateTime time;
  final bool read;

  const ChatMessage({
    required this.id,
    required this.sender,
    this.type = ChatType.text,
    required this.content,
    required this.time,
    this.read = false,
  });
}

class ChatThread {
  final String id;
  final String tenantNama;
  final String? logoUrl;
  final String lastMessage;
  final DateTime lastTime;
  final int unread;
  final List<ChatMessage> messages;

  const ChatThread({
    required this.id,
    required this.tenantNama,
    this.logoUrl,
    required this.lastMessage,
    required this.lastTime,
    this.unread = 0,
    this.messages = const [],
  });
}
