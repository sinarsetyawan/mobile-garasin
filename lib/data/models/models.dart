// Plain Dart domain models for GARASIN.
//
// Field names mirror the backend DTOs already mapped from service-mitra-bengkel
// (BookingServiceResponse, AntrianResponse, TransaksiResponse, PenjualanResponse,
// PromoResponse, PelangganResponse, etc.) so a future customer API maps 1:1.

import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';

import '../../core/theme/app_colors.dart';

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
  final DateTime? tanggalLahir;
  final String? jenisKelamin;
  final String? status;
  final DateTime? createdAt;
  final DateTime? lastLoginAt;

  const Customer({
    required this.id,
    required this.nama,
    required this.email,
    required this.noHp,
    this.fotoUrl,
    this.alamat,
    this.tanggalLahir,
    this.jenisKelamin,
    this.status,
    this.createdAt,
    this.lastLoginAt,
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
  final DateTime? createdAt;

  const Vehicle({
    required this.id,
    required this.platNomor,
    required this.merk,
    required this.tipe,
    required this.tahun,
    required this.kmTerakhir,
    this.fotoUrl,
    this.createdAt,
  });

  String get label => '$merk $tipe';

  /// Parses the nested `vehicle` object from a transaksi response. The transaksi
  /// snapshot only carries merk/tipe/platNomor/tahun; the rest default.
  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
        id: '${json['id'] ?? ''}',
        platNomor: (json['platNomor'] ?? '') as String,
        merk: (json['merk'] ?? '') as String,
        tipe: (json['tipe'] ?? '') as String,
        tahun: (json['tahun'] as num?)?.toInt() ?? 0,
        kmTerakhir: (json['kmTerakhir'] as num?)?.toInt() ?? 0,
        fotoUrl: (json['fotoUrl'] as String?)?.isEmpty ?? true
            ? null
            : json['fotoUrl'] as String,
        createdAt: (json['createdAt'] ?? json['created_at']) is String
            ? DateTime.tryParse(
                (json['createdAt'] ?? json['created_at']) as String)
            : null,
      );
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

/// Booking lifecycle, 1:1 dengan status backend
/// (BOOKED, CHECKIN, CANCEL, NO_SHOW, DONE).
enum BookingStatus { booked, checkin, cancel, noShow, done }

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
        BookingStatus.booked => 'Menunggu Check-in',
        BookingStatus.checkin => 'Check-in',
        BookingStatus.cancel => 'Dibatalkan',
        BookingStatus.noShow => 'Tidak Hadir',
        BookingStatus.done => 'Selesai',
      };

  Color get color => switch (this) {
        BookingStatus.booked => AppColors.primary,
        BookingStatus.checkin => AppColors.warning,
        BookingStatus.done => AppColors.success,
        BookingStatus.cancel => AppColors.danger,
        BookingStatus.noShow => AppColors.danger,
      };

  /// Booking masih berjalan (tampil di tab Aktif).
  bool get isActive =>
      this == BookingStatus.booked || this == BookingStatus.checkin;

  /// Pelanggan boleh membatalkan sendiri hanya sebelum check-in.
  bool get canCancel => this == BookingStatus.booked;

  /// Pelanggan boleh check-in (scan QR di lokasi) selama masih BOOKED.
  bool get canCheckin => this == BookingStatus.booked;
}

/// Maps the backend `status_booking` string (BOOKED/CHECKIN/CANCEL/NO_SHOW/DONE)
/// to the app's [BookingStatus].
BookingStatus bookingStatusFromApi(String? raw) => switch (raw) {
      'BOOKED' => BookingStatus.booked,
      'CHECKIN' => BookingStatus.checkin,
      'CANCEL' => BookingStatus.cancel,
      'NO_SHOW' => BookingStatus.noShow,
      'DONE' => BookingStatus.done,
      _ => BookingStatus.booked,
    };

/// Maps the backend transaksi `status_servis` string
/// (draft/proses/selesai/batal) to the app's [BookingStatus] so the service
/// history screens can reuse the shared label/color helpers. `selesai` and
/// `batal` line up with the "Selesai"/"Dibatalkan" filters.
BookingStatus serviceStatusFromServis(String? raw) =>
    switch (raw?.toLowerCase()) {
      'selesai' => BookingStatus.done,
      'batal' => BookingStatus.cancel,
      'proses' => BookingStatus.checkin,
      'draft' => BookingStatus.booked,
      _ => BookingStatus.booked,
    };

/// Human label for the transaksi `status_pembayaran` string
/// (lunas/belum_lunas/draft/batal).
String paymentStatusLabel(String? raw) => switch (raw?.toLowerCase()) {
      'lunas' => 'Lunas',
      'belum_lunas' => 'Belum Lunas',
      'belum lunas' => 'Belum Lunas',
      'draft' => 'Draft',
      'batal' => 'Batal',
      _ => '-',
    };

/// Color for a payment status: green when settled, red when cancelled,
/// amber when outstanding/draft.
Color paymentStatusColor(String? raw) => switch (raw?.toLowerCase()) {
      'lunas' => AppColors.success,
      'batal' => AppColors.danger,
      _ => AppColors.warning,
    };

/// A bengkel (cabang) the customer can book at.
class Bengkel {
  final String id;
  final String kodeCabang;
  final String namaCabang;
  final String alamat;
  final String? telepon;
  final double? latitude;
  final double? longitude;
  final String? namaPerusahaan;
  final double? jarakMeter;

  const Bengkel({
    required this.id,
    required this.kodeCabang,
    required this.namaCabang,
    required this.alamat,
    this.telepon,
    this.latitude,
    this.longitude,
    this.namaPerusahaan,
    this.jarakMeter,
  });

  factory Bengkel.fromJson(Map<String, dynamic> json) => Bengkel(
        id: '${json['id'] ?? ''}',
        kodeCabang: (json['kodeCabang'] ?? '') as String,
        namaCabang: (json['namaCabang'] ?? '') as String,
        alamat: (json['alamat'] ?? '') as String,
        telepon: (json['telepon'] as String?)?.isEmpty ?? true
            ? null
            : json['telepon'] as String,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        namaPerusahaan: (json['namaPerusahaan'] as String?)?.isEmpty ?? true
            ? null
            : json['namaPerusahaan'] as String,
        jarakMeter: (json['jarakMeter'] as num?)?.toDouble(),
      );
}

/// Satu hari jadwal operasional cabang. [hari] mengikuti ISO DayOfWeek
/// (1=Senin .. 7=Minggu). [jamBuka]/[jamTutup] berformat "HH:mm:ss" (atau null
/// saat hari libur).
class JadwalOperasional {
  final int hari;
  final String namaHari;
  final bool isLibur;
  final String? jamBuka;
  final String? jamTutup;

  const JadwalOperasional({
    required this.hari,
    required this.namaHari,
    this.isLibur = false,
    this.jamBuka,
    this.jamTutup,
  });

  /// Teks jam operasional siap tampil: "Tutup" saat libur, atau "HH:mm - HH:mm".
  String get jamRange =>
      isLibur ? 'Tutup' : '${_hhmm(jamBuka)} - ${_hhmm(jamTutup)}';

  static String _hhmm(String? raw) =>
      (raw == null || raw.length < 5) ? '-' : raw.substring(0, 5);

  factory JadwalOperasional.fromJson(Map<String, dynamic> json) =>
      JadwalOperasional(
        hari: (json['hari'] as num?)?.toInt() ?? 0,
        namaHari: (json['namaHari'] ?? '') as String,
        isLibur: json['isLibur'] == true,
        jamBuka: (json['jamBuka'] as String?)?.isEmpty ?? true
            ? null
            : json['jamBuka'] as String,
        jamTutup: (json['jamTutup'] as String?)?.isEmpty ?? true
            ? null
            : json['jamTutup'] as String,
      );
}

/// Tanggal libur khusus (mis. hari raya) sebuah cabang.
class LiburKhusus {
  final DateTime? tanggal;
  final String? keterangan;

  const LiburKhusus({this.tanggal, this.keterangan});

  factory LiburKhusus.fromJson(Map<String, dynamic> json) => LiburKhusus(
        tanggal: DateTime.tryParse('${json['tanggal'] ?? ''}'),
        keterangan: (json['keterangan'] as String?)?.isEmpty ?? true
            ? null
            : json['keterangan'] as String,
      );
}

/// Layanan cabang yang dipublish untuk booking online.
class PublishedLayanan {
  final String layananId;
  final String kodeLayanan;
  final String namaLayanan;
  final double hargaLayanan;
  final int? durasi;

  const PublishedLayanan({
    required this.layananId,
    required this.kodeLayanan,
    required this.namaLayanan,
    required this.hargaLayanan,
    this.durasi,
  });

  factory PublishedLayanan.fromJson(Map<String, dynamic> json) =>
      PublishedLayanan(
        layananId: '${json['layananId'] ?? ''}',
        kodeLayanan: (json['kodeLayanan'] ?? '') as String,
        namaLayanan: (json['namaLayanan'] ?? '') as String,
        hargaLayanan: (json['hargaLayanan'] as num?)?.toDouble() ?? 0,
        durasi: (json['durasi'] as num?)?.toInt(),
      );
}

/// One page of published layanan from `/api/booking/bengkel/:id/layanan`.
class PublishedLayananPage {
  final List<PublishedLayanan> items;
  final int page;
  final int total;
  final bool hasMore;

  const PublishedLayananPage({
    required this.items,
    required this.page,
    required this.total,
    required this.hasMore,
  });
}

/// Satu layanan yang tercatat pada booking.
class BookingLayananItem {
  final String layananId;
  final String kodeLayanan;
  final String namaLayanan;
  final double hargaLayanan;
  final int? durasi;

  const BookingLayananItem({
    required this.layananId,
    required this.kodeLayanan,
    required this.namaLayanan,
    required this.hargaLayanan,
    this.durasi,
  });

  factory BookingLayananItem.fromJson(Map<String, dynamic> json) =>
      BookingLayananItem(
        layananId: '${json['layananId'] ?? ''}',
        kodeLayanan: (json['kodeLayanan'] ?? '') as String,
        namaLayanan: (json['namaLayanan'] ?? '') as String,
        hargaLayanan: (json['hargaLayanan'] as num?)?.toDouble() ?? 0,
        durasi: (json['durasi'] as num?)?.toInt(),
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
  final String? kodeBooking;
  final String? keluhan;
  final List<BookingLayananItem> layananItems;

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
    this.kodeBooking,
    this.keluhan,
    this.layananItems = const [],
  });

  /// Total estimasi pengerjaan dari durasi semua layanan terpilih (menit).
  int get estimasiPengerjaanMenit =>
      layananItems.fold(0, (sum, l) => sum + (l.durasi ?? 0));

  /// Human label for the booking channel (ONLINE / WALK_IN / FRONTDESK).
  String get channelLabel => switch (channel.toUpperCase()) {
        'ONLINE' => 'Online',
        'WALK_IN' => 'Walk-in',
        'FRONTDESK' => 'Frontdesk',
        _ => channel,
      };

  factory Booking.fromJson(Map<String, dynamic> json) {
    final rawItems = json['layananItems'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((e) =>
                BookingLayananItem.fromJson(e.cast<String, dynamic>()))
            .toList()
        : const <BookingLayananItem>[];

    return Booking(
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
      kodeBooking: (json['kodeBooking'] as String?)?.isEmpty ?? true
          ? null
          : json['kodeBooking'] as String,
      keluhan: (json['keluhan'] as String?)?.isEmpty ?? true
          ? null
          : json['keluhan'] as String,
      layananItems: items,
    );
  }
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

/// Live queue status, mirip nilai yang dipakai backend & UI petugas
/// (WAITING, CALLING, ON_PROGRESS, DONE, SKIPPED, CANCEL).
enum AntrianStatus { waiting, calling, onProgress, done, skipped, cancel }

extension AntrianStatusX on AntrianStatus {
  String get label => switch (this) {
        AntrianStatus.waiting => 'Menunggu',
        AntrianStatus.calling => 'Memanggil',
        AntrianStatus.onProgress => 'Sedang Dikerjakan',
        AntrianStatus.done => 'Selesai',
        AntrianStatus.skipped => 'Dilewati',
        AntrianStatus.cancel => 'Dibatalkan',
      };

  bool get isTerminal =>
      this == AntrianStatus.skipped || this == AntrianStatus.cancel;
}

/// Urutan alur normal untuk stepper (tanpa status terminal).
const kAntrianFlow = [
  AntrianStatus.waiting,
  AntrianStatus.calling,
  AntrianStatus.onProgress,
  AntrianStatus.done,
];

class Antrian {
  final String id;
  final String nomorAntrian;
  final String tenantNama;
  final AntrianStatus status;
  final int posisi; // antrian di depan
  final int estimasiMenit;
  final int? durasiPengerjaanMenit;
  final int? durasiLayananMenit;
  final DateTime? perkiraanDipanggil;
  final DateTime? perkiraanSelesai;
  final DateTime? disarankanDatang;
  final DateTime? tanggal;
  final int? nomorLoket; // diisi saat status CALLING

  const Antrian({
    required this.id,
    required this.nomorAntrian,
    required this.tenantNama,
    required this.status,
    required this.posisi,
    required this.estimasiMenit,
    this.durasiPengerjaanMenit,
    this.durasiLayananMenit,
    this.perkiraanDipanggil,
    this.perkiraanSelesai,
    this.disarankanDatang,
    this.tanggal,
    this.nomorLoket,
  });
}

class ServiceItem {
  final String nama;
  final double harga;
  final int qty;
  final bool isSparepart;

  /// Jasa-only detail: the mechanic who handled this service line. Null for sparepart.
  final String? mekanik;

  /// Goods-only detail (sparepart): unit code & unit of measure. Null for jasa.
  final String? kodeBarang;
  final String? satuan;

  const ServiceItem({
    required this.nama,
    required this.harga,
    this.qty = 1,
    this.isSparepart = false,
    this.mekanik,
    this.kodeBarang,
    this.satuan,
  });

  double get subtotal => harga * qty;

  factory ServiceItem.fromJson(Map<String, dynamic> json) => ServiceItem(
        nama: (json['nama'] ?? '') as String,
        harga: (json['harga'] as num?)?.toDouble() ?? 0,
        qty: (json['qty'] as num?)?.toInt() ?? 1,
        isSparepart: json['isSparepart'] == true,
        mekanik: (json['mekanik'] as String?)?.isEmpty ?? true
            ? null
            : json['mekanik'] as String,
        kodeBarang: (json['kodeBarang'] as String?)?.isEmpty ?? true
            ? null
            : json['kodeBarang'] as String,
        satuan: (json['satuan'] as String?)?.isEmpty ?? true
            ? null
            : json['satuan'] as String,
      );
}

class ServiceHistory {
  final String id;
  final String kodeTransaksi;
  final DateTime tanggal;
  final String tenantNama;
  final String namaCabang;
  final Vehicle vehicle;
  final String mekanik;
  final String namaKasir;
  final int kmServis;
  final String keluhan;
  final List<ServiceItem> jasa;
  final List<ServiceItem> sparepart;
  final double subtotalLayanan;
  final double subtotalBarang;
  final double diskon;
  final double diskonPersen;
  final String promoKode;
  final String promoNama;
  final double nominalPromo;
  final double pajak;
  final double feePlatform;
  final double total;
  final String metodeBayar;
  final double nominalDiterima;
  final double kembalian;
  final BookingStatus status;
  final String statusPembayaran;
  final List<String> fotoUrls;

  const ServiceHistory({
    required this.id,
    required this.kodeTransaksi,
    required this.tanggal,
    required this.tenantNama,
    this.namaCabang = '',
    required this.vehicle,
    required this.mekanik,
    this.namaKasir = '',
    required this.kmServis,
    this.keluhan = '',
    required this.jasa,
    required this.sparepart,
    this.subtotalLayanan = 0,
    this.subtotalBarang = 0,
    this.diskon = 0,
    this.diskonPersen = 0,
    this.promoKode = '',
    this.promoNama = '',
    this.nominalPromo = 0,
    this.pajak = 0,
    this.feePlatform = 0,
    required this.total,
    this.metodeBayar = '',
    this.nominalDiterima = 0,
    this.kembalian = 0,
    required this.status,
    this.statusPembayaran = '',
    this.fotoUrls = const [],
  });

  factory ServiceHistory.fromJson(Map<String, dynamic> json) {
    List<ServiceItem> items(dynamic raw) => raw is List
        ? raw
            .whereType<Map>()
            .map((e) => ServiceItem.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <ServiceItem>[];
    double money(dynamic v) => (v as num?)?.toDouble() ?? 0;
    final vehicle = json['vehicle'];
    return ServiceHistory(
      id: '${json['id'] ?? ''}',
      kodeTransaksi: (json['kodeTransaksi'] ?? '') as String,
      tanggal: DateTime.tryParse('${json['tanggal'] ?? ''}')?.toLocal() ??
          DateTime.now(),
      tenantNama: (json['tenantNama'] ?? '') as String,
      namaCabang: (json['namaCabang'] ?? '') as String,
      vehicle: Vehicle.fromJson(
          vehicle is Map ? vehicle.cast<String, dynamic>() : const {}),
      mekanik: (json['mekanik'] as String?)?.isEmpty ?? true
          ? '-'
          : json['mekanik'] as String,
      namaKasir: (json['namaKasir'] ?? '') as String,
      kmServis: (json['kmServis'] as num?)?.toInt() ?? 0,
      keluhan: (json['keluhan'] ?? '') as String,
      jasa: items(json['jasa']),
      sparepart: items(json['sparepart']),
      subtotalLayanan: money(json['subtotalLayanan']),
      subtotalBarang: money(json['subtotalBarang']),
      diskon: money(json['diskon']),
      diskonPersen: money(json['diskonPersen']),
      promoKode: (json['promoKode'] ?? '') as String,
      promoNama: (json['promoNama'] ?? '') as String,
      nominalPromo: money(json['nominalPromo']),
      pajak: money(json['pajak']),
      feePlatform: money(json['feePlatform']),
      total: money(json['total']),
      metodeBayar: (json['metodeBayar'] ?? '') as String,
      nominalDiterima: money(json['nominalDiterima']),
      kembalian: money(json['kembalian']),
      status: serviceStatusFromServis(json['statusServis'] as String?),
      statusPembayaran: (json['statusPembayaran'] ?? '') as String,
      fotoUrls: (json['fotoUrls'] is List)
          ? (json['fotoUrls'] as List).whereType<String>().toList()
          : const [],
    );
  }
}

class SaleItem {
  final String nama;
  final String? kodeBarang;
  final int qty;

  /// Harga satuan (snapshot saat transaksi).
  final double harga;

  /// Total baris (snapshot); fallback ke `qty * harga` jika tidak dikirim.
  final double? totalHarga;

  const SaleItem({
    required this.nama,
    this.kodeBarang,
    required this.qty,
    required this.harga,
    this.totalHarga,
  });

  double get total => totalHarga ?? qty * harga;

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
        nama: (json['namaBarangSnapshot'] ?? json['nama'] ?? '') as String,
        kodeBarang: (json['kodeBarang'] as String?)?.isEmpty ?? true
            ? null
            : json['kodeBarang'] as String,
        qty: (json['jumlah'] as num?)?.toInt() ??
            (json['qty'] as num?)?.toInt() ??
            1,
        harga: (json['hargaBarangSnapshot'] as num?)?.toDouble() ??
            (json['harga'] as num?)?.toDouble() ??
            0,
        totalHarga: (json['totalHarga'] as num?)?.toDouble(),
      );
}

class SaleHistory {
  final String id;
  final String noFaktur;
  final DateTime tanggal;
  final String tenantNama;
  final List<SaleItem> items;

  /// Total tampil = finalTotal bila tersedia, jika tidak totalPenjualan.
  final double total;

  // Pelanggan
  final String pelangganNama;
  final String pelangganHp;
  final String pelangganEmail;
  final String pelangganAlamat;

  // Finansial
  final double subtotal;
  final double diskonPersen;
  final double diskon;
  final String promoNama;
  final double nominalPromo;
  final double pajakPersen;
  final double nilaiPajak;
  final double feePlatform;
  final double pembulatan;
  final double finalTotal;

  // Pembayaran
  final String metodeBayar;
  final double nominalDiterima;
  final double kembalian;
  final String statusPembayaran;
  final String keterangan;

  const SaleHistory({
    required this.id,
    required this.noFaktur,
    required this.tanggal,
    required this.tenantNama,
    required this.items,
    required this.total,
    this.pelangganNama = '',
    this.pelangganHp = '',
    this.pelangganEmail = '',
    this.pelangganAlamat = '',
    this.subtotal = 0,
    this.diskonPersen = 0,
    this.diskon = 0,
    this.promoNama = '',
    this.nominalPromo = 0,
    this.pajakPersen = 0,
    this.nilaiPajak = 0,
    this.feePlatform = 0,
    this.pembulatan = 0,
    this.finalTotal = 0,
    this.metodeBayar = '',
    this.nominalDiterima = 0,
    this.kembalian = 0,
    this.statusPembayaran = '',
    this.keterangan = '',
  });

  factory SaleHistory.fromJson(Map<String, dynamic> json) {
    double money(dynamic v) => (v as num?)?.toDouble() ?? 0;
    final raw = json['details'];
    final items = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => SaleItem.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <SaleItem>[];
    final totalPenjualan = money(json['totalPenjualan']);
    final finalTotal = money(json['finalTotal']);
    final tanggalStr = json['tanggalBayar'] ?? json['createdAt'] ?? '';
    return SaleHistory(
      id: '${json['id'] ?? ''}',
      noFaktur: (json['noFaktur'] ?? '') as String,
      tanggal: DateTime.tryParse('$tanggalStr')?.toLocal() ?? DateTime.now(),
      tenantNama: (json['tenantNama'] ?? '') as String,
      items: items,
      total: finalTotal > 0 ? finalTotal : totalPenjualan,
      pelangganNama: (json['pelangganNama'] ?? '') as String,
      pelangganHp: (json['pelangganHp'] ?? '') as String,
      pelangganEmail: (json['pelangganEmail'] ?? '') as String,
      pelangganAlamat: (json['pelangganAlamat'] ?? '') as String,
      subtotal: money(json['subtotalPenjualan']),
      diskonPersen: money(json['diskonPersen']),
      diskon: money(json['diskon']),
      promoNama: (json['promoNama'] ?? '') as String,
      nominalPromo: money(json['nominalPromo']),
      pajakPersen: money(json['pajakPersen']),
      nilaiPajak: money(json['nilaiPajak']),
      feePlatform: money(json['feePlatform']),
      pembulatan: money(json['pembulatan']),
      finalTotal: finalTotal,
      metodeBayar: (json['metodeBayar'] ?? '') as String,
      nominalDiterima: money(json['nominalDiterima']),
      kembalian: money(json['kembalian']),
      statusPembayaran: (json['statusPembayaran'] ?? '') as String,
      keterangan: (json['keterangan'] ?? '') as String,
    );
  }
}

enum ReminderStatus { aman, segera, terlambat }

extension ReminderStatusX on ReminderStatus {
  String get label => switch (this) {
        ReminderStatus.aman => 'Aman',
        ReminderStatus.segera => 'Segera Service',
        ReminderStatus.terlambat => 'Terlambat Service',
      };
}

/// A service reminder for a single replaced component (one transaksi_barang
/// row with status_reminder = OPEN). The lifecycle [statusReminder] is
/// OPEN/DONE/DISMISS; [severity] (Aman/Segera/Terlambat) is derived for display.
class Reminder {
  final String id;
  final String namaBarang;
  final String? kodeBarang;
  final Vehicle vehicle;
  final int? kmService;
  final int? kmReminder;
  final int? kmTerakhir;
  final DateTime? tanggalService;
  final DateTime? tanggalReminder;
  final int? intervalKm;
  final int? intervalBulan;
  final String statusReminder;

  const Reminder({
    required this.id,
    required this.namaBarang,
    this.kodeBarang,
    required this.vehicle,
    this.kmService,
    this.kmReminder,
    this.kmTerakhir,
    this.tanggalService,
    this.tanggalReminder,
    this.intervalKm,
    this.intervalBulan,
    this.statusReminder = 'OPEN',
  });

  /// Sisa KM hingga jatuh tempo (negatif = sudah terlewat). Null bila data KM
  /// tidak lengkap.
  int? get sisaKm => (kmReminder != null && kmTerakhir != null)
      ? kmReminder! - kmTerakhir!
      : null;

  /// Display severity derived from KM and due date.
  ReminderStatus get severity {
    final now = DateTime.now();
    final overdueKm = kmReminder != null && kmTerakhir != null && kmTerakhir! >= kmReminder!;
    final overdueDate = tanggalReminder != null && !now.isBefore(tanggalReminder!);
    if (overdueKm || overdueDate) return ReminderStatus.terlambat;

    final soonKm = sisaKm != null && sisaKm! <= 500;
    final soonDate =
        tanggalReminder != null && tanggalReminder!.difference(now).inDays <= 14;
    if (soonKm || soonDate) return ReminderStatus.segera;
    return ReminderStatus.aman;
  }

  factory Reminder.fromJson(Map<String, dynamic> json) {
    int? toInt(dynamic v) => (v as num?)?.toInt();
    DateTime? toDate(dynamic v) =>
        (v is String && v.isNotEmpty) ? DateTime.tryParse(v) : null;

    final vehicleJson = json['vehicle'] ?? json['kendaraan'];
    return Reminder(
      id: '${json['id'] ?? ''}',
      namaBarang: (json['namaBarang'] ?? json['nama_barang'] ?? '') as String,
      kodeBarang: (json['kodeBarang'] ?? json['kode_barang']) as String?,
      vehicle: vehicleJson is Map
          ? Vehicle.fromJson(vehicleJson.cast<String, dynamic>())
          : const Vehicle(
              id: '', platNomor: '', merk: '', tipe: '', tahun: 0, kmTerakhir: 0),
      kmService: toInt(json['kmService'] ?? json['km_service']),
      kmReminder: toInt(json['kmReminder'] ?? json['km_reminder']),
      kmTerakhir: toInt(json['kmTerakhir'] ?? json['km_terakhir']),
      tanggalService: toDate(json['tanggalService'] ?? json['tanggal_service']),
      tanggalReminder: toDate(json['tanggalReminder'] ?? json['tanggal_reminder']),
      intervalKm: toInt(json['intervalKm'] ?? json['interval_km']),
      intervalBulan: toInt(json['intervalBulan'] ?? json['interval_bulan']),
      statusReminder:
          (json['statusReminder'] ?? json['status_reminder'] ?? 'OPEN') as String,
    );
  }
}

enum NotifCategory { antrian, booking, service, reminder, promo, pembayaran }

extension NotifCategoryX on NotifCategory {
  String get label => switch (this) {
        NotifCategory.antrian => 'Antrian',
        NotifCategory.booking => 'Booking',
        NotifCategory.service => 'Service',
        NotifCategory.reminder => 'Reminder',
        NotifCategory.promo => 'Promo',
        NotifCategory.pembayaran => 'Pembayaran',
      };

  /// Maps a backend `notificationType` (e.g. `ANTRIAN_CALLING`) to a category.
  static NotifCategory fromType(String? type) {
    final t = (type ?? '').toUpperCase();
    if (t.startsWith('ANTRIAN')) return NotifCategory.antrian;
    if (t.startsWith('BOOKING')) return NotifCategory.booking;
    if (t.startsWith('SERVICE')) return NotifCategory.service;
    if (t.startsWith('REMINDER')) return NotifCategory.reminder;
    if (t.startsWith('PROMO')) return NotifCategory.promo;
    if (t.startsWith('PEMBAYARAN') || t.startsWith('PAYMENT')) {
      return NotifCategory.pembayaran;
    }
    return NotifCategory.service;
  }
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

  /// Parses one item from the Go `/api/notification` response shape.
  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    final created = json['createdAt'] ?? json['sentAt'];
    return NotificationItem(
      id: '${json['id'] ?? ''}',
      category: NotifCategoryX.fromType(json['notificationType'] as String?),
      title: (json['title'] ?? '') as String,
      body: (json['message'] ?? '') as String,
      time: created is String
          ? (DateTime.tryParse(created)?.toLocal() ?? DateTime.now())
          : DateTime.now(),
      read: json['isRead'] == true,
    );
  }

  /// Returns a copy marked as read (for optimistic local UI updates).
  NotificationItem markedRead() => NotificationItem(
        id: id,
        category: category,
        title: title,
        body: body,
        time: time,
        read: true,
      );
}

/// One server-paginated page of notifications.
class NotificationPage {
  final List<NotificationItem> items;
  final int page;
  final bool hasMore;

  const NotificationPage({
    required this.items,
    required this.page,
    required this.hasMore,
  });
}

/// A single benefit (manfaat) of a promo, e.g. a 10% discount.
class PromoBenefit {
  final String benefitType;
  final double? benefitValue;

  const PromoBenefit({required this.benefitType, this.benefitValue});

  factory PromoBenefit.fromJson(Map<String, dynamic> json) => PromoBenefit(
        benefitType: (json['benefitType'] ?? '') as String,
        benefitValue: (json['benefitValue'] as num?)?.toDouble(),
      );
}

/// A promo/voucher shown to the customer. Mirrors the mitra-bengkel
/// `/api/promo` response (read-only on the app side).
class Promo {
  final String id;
  final String kode;
  final String nama;
  final String deskripsi;
  final String promoKind;
  final String? cabangId;
  final String? namaCabang;
  final DateTime mulai; // tanggalMulai
  final DateTime selesai; // tanggalSelesai
  final int? kuota;
  final int kuotaTerpakai;
  final String status;
  final List<PromoBenefit> benefits;

  const Promo({
    required this.id,
    required this.kode,
    required this.nama,
    required this.deskripsi,
    required this.mulai,
    required this.selesai,
    this.promoKind = 'PROMOTION',
    this.cabangId,
    this.namaCabang,
    this.kuota,
    this.kuotaTerpakai = 0,
    this.status = '1',
    this.benefits = const [],
  });

  /// Label for the cabang scope: a cabang name, or "Semua Cabang" when the
  /// promo applies to every branch of the tenant.
  String get cabangLabel =>
      (namaCabang != null && namaCabang!.isNotEmpty) ? namaCabang! : 'Semua Cabang';

  /// Short, human-readable summary of the headline (first) benefit, e.g.
  /// "Diskon 10%" or "Potongan Rp 50.000". Null when there is no benefit.
  String? get benefitSummary {
    if (benefits.isEmpty) return null;
    final b = benefits.first;
    final v = b.benefitValue;
    switch (b.benefitType) {
      case 'PERCENTAGE_DISCOUNT':
        return v == null ? 'Diskon' : 'Diskon ${_trimNum(v)}%';
      case 'FIXED_DISCOUNT':
        return v == null ? 'Potongan harga' : 'Potongan ${Formatters.rupiah(v)}';
      case 'FREE_SERVICE':
        return 'Gratis layanan';
      case 'FREE_PRODUCT':
        return 'Gratis produk';
      case 'REWARD_POINT':
        return v == null ? 'Bonus poin' : 'Bonus ${_trimNum(v)} poin';
      default:
        return b.benefitType;
    }
  }

  static String _trimNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  factory Promo.fromJson(Map<String, dynamic> json) {
    final benefitsRaw = json['benefits'];
    return Promo(
      id: '${json['id'] ?? ''}',
      kode: (json['kode'] ?? '') as String,
      nama: (json['nama'] ?? '') as String,
      deskripsi: (json['deskripsi'] ?? '') as String,
      promoKind: (json['promoKind'] ?? 'PROMOTION') as String,
      cabangId: json['cabangId'] == null ? null : '${json['cabangId']}',
      namaCabang: json['namaCabang'] as String?,
      mulai: DateTime.tryParse('${json['tanggalMulai'] ?? ''}') ?? DateTime.now(),
      selesai: DateTime.tryParse('${json['tanggalSelesai'] ?? ''}') ?? DateTime.now(),
      kuota: (json['kuota'] as num?)?.toInt(),
      kuotaTerpakai: (json['kuotaTerpakai'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? '1') as String,
      benefits: benefitsRaw is List
          ? benefitsRaw
              .whereType<Map>()
              .map((e) => PromoBenefit.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [],
    );
  }
}

/// One server-paginated page of promos.
class PromoPage {
  final List<Promo> items;
  final int page;
  final bool hasMore;

  const PromoPage({
    required this.items,
    required this.page,
    required this.hasMore,
  });
}

// ---------------------------------------------------------------------------
// Feedback
// ---------------------------------------------------------------------------

/// Rating satu aspek layanan pada hasil feedback.
class FeedbackRating {
  final String kategori;
  final int rating;

  const FeedbackRating({required this.kategori, required this.rating});

  factory FeedbackRating.fromJson(Map<String, dynamic> json) => FeedbackRating(
        kategori: (json['kategori'] ?? '') as String,
        rating: (json['rating'] as num?)?.toInt() ?? 0,
      );
}

/// Hasil feedback pelanggan untuk sebuah transaksi, termasuk balasan cabang.
class FeedbackResult {
  final String transaksiId;
  final List<FeedbackRating> ratings;
  final String? komentar;
  final String? balasan; // tanggapan cabang
  final String status; // OPEN / RESOLVED / CLOSED
  final double avgRating;

  const FeedbackResult({
    required this.transaksiId,
    required this.ratings,
    this.komentar,
    this.balasan,
    this.status = 'OPEN',
    this.avgRating = 0,
  });

  factory FeedbackResult.fromJson(Map<String, dynamic> json) {
    final raw = json['ratings'];
    return FeedbackResult(
      transaksiId: '${json['transaksiId'] ?? ''}',
      ratings: raw is List
          ? raw
              .whereType<Map>()
              .map((e) => FeedbackRating.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [],
      komentar: (json['komentar'] as String?)?.isEmpty ?? true
          ? null
          : json['komentar'] as String,
      balasan: (json['balasan'] as String?)?.isEmpty ?? true
          ? null
          : json['balasan'] as String,
      status: (json['status'] ?? 'OPEN') as String,
      avgRating: (json['avgRating'] as num?)?.toDouble() ?? 0,
    );
  }
}
