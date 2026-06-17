import '../models/models.dart';

/// In-memory seed data powering the mock repositories.
class MockData {
  MockData._();

  static final Customer customer = Customer(
    id: 'c1',
    nama: 'Sinar Setyawan',
    email: 'sinarsetyawan45@gmail.com',
    noHp: '0812 3456 7890',
    alamat: 'Jl. Pemuda No. 12, Semarang',
  );

  static final List<Tenant> tenants = [
    Tenant(
      id: 't1',
      nama: 'Garasin Motor Semarang',
      alamat: 'Jl. Pandanaran No. 88, Semarang',
      cabang: 'Cabang Pusat',
      telepon: '024-7654321',
      joinedAt: DateTime(2023, 3, 12),
    ),
    Tenant(
      id: 't2',
      nama: 'Garasin Motor Jakarta',
      alamat: 'Jl. Sudirman Kav. 21, Jakarta Pusat',
      cabang: 'Cabang Sudirman',
      telepon: '021-5551234',
      joinedAt: DateTime(2024, 1, 5),
    ),
    Tenant(
      id: 't3',
      nama: 'Garasin Auto Care Bandung',
      alamat: 'Jl. Dago No. 145, Bandung',
      cabang: 'Cabang Dago',
      telepon: '022-2033445',
      joinedAt: DateTime(2024, 9, 20),
    ),
  ];

  static final List<Vehicle> vehicles = [
    Vehicle(
      id: 'v1',
      platNomor: 'H 1234 AB',
      merk: 'Toyota',
      tipe: 'Avanza Veloz',
      tahun: 2021,
      kmTerakhir: 48250,
    ),
    Vehicle(
      id: 'v2',
      platNomor: 'H 8899 CD',
      merk: 'Honda',
      tipe: 'Vario 160',
      tahun: 2023,
      kmTerakhir: 12400,
    ),
  ];

  static final List<Layanan> layanan = [
    Layanan(id: 'l1', namaLayanan: 'Servis Ringan / Tune Up', durasiMenit: 60, harga: 250000),
    Layanan(id: 'l2', namaLayanan: 'Ganti Oli Mesin', durasiMenit: 30, harga: 120000),
    Layanan(id: 'l3', namaLayanan: 'Servis AC', durasiMenit: 90, harga: 350000),
    Layanan(id: 'l4', namaLayanan: 'Spooring & Balancing', durasiMenit: 75, harga: 280000),
    Layanan(id: 'l5', namaLayanan: 'Ganti Kampas Rem', durasiMenit: 45, harga: 200000),
    Layanan(id: 'l6', namaLayanan: 'Cuci & Detailing', durasiMenit: 60, harga: 150000),
  ];

  static final List<String> jamTersedia = [
    '08:00', '09:00', '10:00', '11:00', '13:00', '14:00', '15:00', '16:00',
  ];

  static List<Booking> bookings = [
    Booking(
      id: 'b1',
      tenantNama: 'Garasin Motor Semarang',
      vehicle: vehicles[0],
      layanan: [layanan[0], layanan[1]],
      tanggal: DateTime.now().add(const Duration(days: 1)),
      jam: '09:00',
      status: BookingStatus.dikonfirmasi,
      nomorAntrian: 'A-007',
    ),
    Booking(
      id: 'b2',
      tenantNama: 'Garasin Motor Semarang',
      vehicle: vehicles[1],
      layanan: [layanan[1]],
      tanggal: DateTime.now().add(const Duration(days: 3)),
      jam: '13:00',
      status: BookingStatus.menunggu,
    ),
    Booking(
      id: 'b3',
      tenantNama: 'Garasin Motor Semarang',
      vehicle: vehicles[0],
      layanan: [layanan[2]],
      tanggal: DateTime.now().subtract(const Duration(days: 10)),
      jam: '10:00',
      status: BookingStatus.selesai,
    ),
  ];

  static final Antrian antrian = Antrian(
    id: 'a1',
    nomorAntrian: 'A-007',
    tenantNama: 'Garasin Motor Semarang',
    vehicle: vehicles[0],
    stage: AntrianStage.pengerjaan,
    posisi: 2,
    estimasiMenit: 35,
  );

  static final List<ServiceHistory> serviceHistory = [
    ServiceHistory(
      id: 'sh1',
      kodeTransaksi: 'TRX-2026-0451',
      tanggal: DateTime(2026, 5, 18),
      tenantNama: 'Garasin Motor Semarang',
      vehicle: vehicles[0],
      mekanik: 'Budi Santoso',
      kmServis: 47800,
      jasa: const [
        ServiceItem(nama: 'Servis Ringan / Tune Up', harga: 250000),
        ServiceItem(nama: 'Ganti Oli Mesin', harga: 120000),
      ],
      sparepart: const [
        ServiceItem(nama: 'Oli Mesin Mesran 10W-40', harga: 95000, qty: 4, isSparepart: true),
        ServiceItem(nama: 'Filter Oli', harga: 45000, isSparepart: true),
      ],
      total: 795000,
      status: BookingStatus.selesai,
    ),
    ServiceHistory(
      id: 'sh2',
      kodeTransaksi: 'TRX-2026-0388',
      tanggal: DateTime(2026, 3, 2),
      tenantNama: 'Garasin Motor Jakarta',
      vehicle: vehicles[1],
      mekanik: 'Andi Pratama',
      kmServis: 9800,
      jasa: const [ServiceItem(nama: 'Servis AC', harga: 350000)],
      sparepart: const [
        ServiceItem(nama: 'Freon R134a', harga: 120000, isSparepart: true),
      ],
      total: 470000,
      status: BookingStatus.selesai,
    ),
    ServiceHistory(
      id: 'sh3',
      kodeTransaksi: 'TRX-2026-0290',
      tanggal: DateTime(2026, 1, 14),
      tenantNama: 'Garasin Motor Semarang',
      vehicle: vehicles[0],
      mekanik: '-',
      kmServis: 45100,
      jasa: const [ServiceItem(nama: 'Spooring & Balancing', harga: 280000)],
      sparepart: const [],
      total: 280000,
      status: BookingStatus.dibatalkan,
    ),
  ];

  static final List<SaleHistory> saleHistory = [
    SaleHistory(
      id: 'p1',
      noFaktur: 'INV-2026-1021',
      tanggal: DateTime(2026, 5, 18),
      tenantNama: 'Garasin Motor Semarang',
      items: const [
        SaleItem(nama: 'Oli Mesin Mesran 10W-40', qty: 4, harga: 95000),
        SaleItem(nama: 'Filter Oli', qty: 1, harga: 45000),
        SaleItem(nama: 'Wiper Blade 14"', qty: 2, harga: 65000),
      ],
      total: 555000,
    ),
    SaleHistory(
      id: 'p2',
      noFaktur: 'INV-2026-0934',
      tanggal: DateTime(2026, 4, 2),
      tenantNama: 'Garasin Auto Care Bandung',
      items: const [
        SaleItem(nama: 'Aki GS Astra NS40', qty: 1, harga: 720000),
      ],
      total: 720000,
    ),
  ];

  static final List<Reminder> reminders = [
    Reminder(
      id: 'r1',
      vehicle: vehicles[0],
      kmTerakhir: 48250,
      jadwalBerikutnya: DateTime.now().add(const Duration(days: 18)),
      status: ReminderStatus.aman,
      catatan: 'Servis berikutnya pada 50.000 km',
    ),
    Reminder(
      id: 'r2',
      vehicle: vehicles[1],
      kmTerakhir: 12400,
      jadwalBerikutnya: DateTime.now().add(const Duration(days: 4)),
      status: ReminderStatus.segera,
      catatan: 'Ganti oli sudah mendekati jadwal',
    ),
  ];

  static final List<NotificationItem> notifications = [
    NotificationItem(
      id: 'n1',
      category: NotifCategory.booking,
      title: 'Booking Dikonfirmasi',
      body: 'Booking servis Toyota Avanza Veloz besok pukul 09:00 telah dikonfirmasi.',
      time: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    NotificationItem(
      id: 'n2',
      category: NotifCategory.reminder,
      title: 'Pengingat Servis',
      body: 'Honda Vario 160 Anda sudah mendekati jadwal ganti oli.',
      time: DateTime.now().subtract(const Duration(hours: 8)),
    ),
    NotificationItem(
      id: 'n3',
      category: NotifCategory.promo,
      title: 'Promo Servis Hemat',
      body: 'Diskon 20% untuk servis AC sepanjang bulan ini di Garasin Semarang!',
      time: DateTime.now().subtract(const Duration(days: 1)),
      read: true,
    ),
    NotificationItem(
      id: 'n4',
      category: NotifCategory.pembayaran,
      title: 'Pembayaran Berhasil',
      body: 'Pembayaran TRX-2026-0451 sebesar Rp 795.000 telah diterima.',
      time: DateTime.now().subtract(const Duration(days: 2)),
      read: true,
    ),
  ];

  static final List<Promo> promos = [
    Promo(
      id: 'pr1',
      kode: 'SERVISHEMAT',
      nama: 'Diskon 20% Servis AC',
      deskripsi: 'Nikmati potongan 20% untuk semua layanan servis AC.',
      mulai: DateTime.now().subtract(const Duration(days: 5)),
      selesai: DateTime.now().add(const Duration(days: 20)),
    ),
    Promo(
      id: 'pr2',
      kode: 'OLIGRATIS',
      nama: 'Gratis Filter Oli',
      deskripsi: 'Gratis filter oli setiap ganti oli mesin paket lengkap.',
      mulai: DateTime.now().subtract(const Duration(days: 2)),
      selesai: DateTime.now().add(const Duration(days: 12)),
    ),
  ];

  static final List<ChatThread> chats = [
    ChatThread(
      id: 'ch1',
      tenantNama: 'Garasin Motor Semarang',
      lastMessage: 'Baik kak, kendaraan sudah masuk tahap pengerjaan ya.',
      lastTime: DateTime.now().subtract(const Duration(minutes: 12)),
      unread: 2,
      messages: [
        ChatMessage(
          id: 'm1',
          sender: ChatSender.customer,
          content: 'Halo, mau tanya progres servis mobil saya gimana ya?',
          time: DateTime.now().subtract(const Duration(minutes: 40)),
          read: true,
        ),
        ChatMessage(
          id: 'm2',
          sender: ChatSender.bengkel,
          content: 'Halo kak Sinar, sedang kami cek sebentar ya.',
          time: DateTime.now().subtract(const Duration(minutes: 30)),
          read: true,
        ),
        ChatMessage(
          id: 'm3',
          sender: ChatSender.bengkel,
          content: 'Baik kak, kendaraan sudah masuk tahap pengerjaan ya.',
          time: DateTime.now().subtract(const Duration(minutes: 12)),
        ),
      ],
    ),
    ChatThread(
      id: 'ch2',
      tenantNama: 'Garasin Motor Jakarta',
      lastMessage: 'Terima kasih sudah servis di tempat kami 🙏',
      lastTime: DateTime.now().subtract(const Duration(days: 1)),
      messages: [
        ChatMessage(
          id: 'm4',
          sender: ChatSender.bengkel,
          content: 'Terima kasih sudah servis di tempat kami 🙏',
          time: DateTime.now().subtract(const Duration(days: 1)),
          read: true,
        ),
      ],
    ),
  ];
}
