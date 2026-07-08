# Flow UI — Garasin App (Customer Mobile App)

Garasin adalah aplikasi mobile Flutter **customer-facing** untuk platform SaaS bengkel multi-tenant "GARASIN – Solusi Servis Kendaraan Indonesia". Aplikasi ini adalah client dari backend `service-mitra-bengkel`. Hanya ada satu role: **Customer/Pelanggan**. Tidak ada UI untuk mekanik/admin/superadmin (itu ada di sistem terpisah `mitra-bengkel`).

Stack: Flutter + Riverpod (state management) + go_router (routing) + Dio (network) + Firebase Messaging (push notif) + local_auth (biometrik) + mobile_scanner (QR check-in) + geolocator (GPS check-in).

---

## 1. Entry Flow (Cold Start)

```
main.dart
  → hydrate token dari secure storage (JWT + tenant terakhir)
  → init Firebase (opsional, gagal pun app tetap jalan tanpa push notif)
  → runApp → SplashScreen
```

**SplashScreen** (`/`) — animasi branding ±2.6 detik, lalu cek `sessionProvider`:

```
                        ┌─────────────────┐
                        │   SplashScreen   │
                        └────────┬─────────┘
                                 │ cek sessionProvider
              ┌──────────────────┼───────────────────────┐
              ▼                  ▼                        ▼
      belum login        login, tenant belum         login, tenant
      → /login           dipilih/multi-tenant         sudah aktif
                          → /tenant-selection          → /home
```

> Catatan: state session di-restore hanya untuk token mentah, bukan objek session lengkap — jadi splash biasanya tetap ke arah login kecuali session sempat terisi ulang di memori (perlu dicek ulang ke tim backend/mobile bila ingin auto-login penuh).

---

## 2. Auth Flow

```
/login ──────────────────────────────────────────────┐
  │  - email/no HP + password                        │
  │  - opsi biometrik (Face ID/fingerprint) jika       │
  │    sebelumnya diaktifkan di Settings               │
  │  - "Lupa Password?" → /forgot-password             │
  │  - "Daftar Sekarang" → /register                   │
  │  - tombol social login = stub (belum aktif)        │
  ▼                                                    │
sukses login                                           │
  │                                                    │
  ├─ tenant aktif ada & tunggal → /home                │
  └─ tenant belum ada/lebih dari satu → /tenant-selection
```

- **Register** (`/register`) — wajib isi `kodeLangganan` (kode tenant/subscription code dari bengkel) + nama, email, no HP, password → sukses → pop kembali ke Login + snackbar konfirmasi.
- **Forgot Password** (`/forgot-password`) — input email → tampil status "terkirim" (endpoint backend saat ini masih stub/no-op).
- **Tenant Selection** (`/tenant-selection`) — muncul saat customer terdaftar di lebih dari satu bengkel (tenant). Memilih tenant memanggil `selectTenant` → backend re-issue JWT baru yang scoped ke tenant tsb. Screen ini juga dipakai ulang sebagai **tenant switcher** (modal) dari Home/Profile untuk pindah tenant tanpa logout.

---

## 3. Struktur Navigasi Utama (Bottom Nav Shell)

`MainShell` — `StatefulShellRoute.indexedStack` dengan 5 branch, masing-masing punya stack navigasi sendiri (state tidak reset saat pindah tab):

```
┌───────────────────────────────────────────────────┐
│                    MainShell                       │
│  ┌────────┬─────────┬─────────┬────────┬─────────┐ │
│  │  Home  │ Booking │ Antrian │ Cabang*│ Profile │ │
│  └────────┴─────────┴─────────┴────────┴─────────┘ │
│      *Cabang tidak punya tombol nav, tapi tetap     │
│       bisa diakses via routing (mis. dari Home)     │
└───────────────────────────────────────────────────┘
```

Semua data yang tenant-scoped (booking, antrian, cabang, promo, notifikasi) otomatis refetch ketika `activeTenant.id` berubah (pindah tenant) — tidak perlu manual refresh di tiap screen.

---

## 4. Home / Dashboard (`/home`)

- Header: sapaan, avatar, ikon lonceng notifikasi (badge = jumlah belum dibaca), chip "Bengkel Aktif" (buka tenant switcher).
- Carousel promo aktif → tap membuka `/promo`.
- Grid "Menu Cepat" (6 shortcut):
  1. Booking Service → `/booking/create`
  2. Antrian Saya → tab Antrian
  3. Riwayat Service → `/history/service`
  4. Riwayat Pembelian → `/history/penjualan`
  5. Reminder Kendaraan → `/reminder`
  6. Informasi Cabang → tab Cabang

---

## 5. Booking Flow

```
BookingListScreen (/booking, tab)
  Tab "Aktif" | Tab "Riwayat"  (infinite scroll, pull-to-refresh, 10/page)
  FAB "Booking Baru" ──────────────► BookingCreateScreen (/booking/create)
                                       Step 1: pilih Bengkel/Cabang
                                       Step 2: pilih tanggal (maks. 60 hari ke depan)
                                       Step 3: konfirmasi ringkasan → submit
                                       → status booking = BOOKED
                                       → dialog sukses → kembali ke list

Setiap kartu booking (status BOOKED) punya aksi:
  - "Batalkan"   → cancel booking
  - "Check-in"   → CheckinScanScreen (scan QR di lokasi cabang)
                     → validasi kode QR cocok dengan kode cabang booking
                     → minta izin & ambil lokasi GPS (geolocator)
                     → panggil API check-in(id, kode, lat, lng)
                     → status BOOKED → CHECKIN, dapat nomor antrian
```

Status booking: `BOOKED → CHECKIN → DONE`, atau berhenti di `CANCEL` / `NO_SHOW`.

---

## 6. Antrian (Live Queue) Flow

```
AntrianScreen (/antrian, tab)
  - Kartu tiket antrian aktif: nomor antrian, nama tenant,
    posisi dalam antrian, estimasi menit (ETA)
  - Jika status = CALLING → banner "menuju loket N"
  - Stepper progres: WAITING → CALLING → ON_PROGRESS → DONE
  - Jika SKIPPED/CANCEL → kartu status berhenti
  - Ikon riwayat di AppBar → AntrianHistoryScreen (/antrian/history)
                              daftar ±7 tiket terakhir + status chip
                              (Selesai/Dilewati/Dibatalkan)
```

---

## 7. Cabang (Informasi Cabang) Flow

```
CabangInfoScreen (/cabang, tab)
  daftar semua cabang tenant aktif: alamat, telp, tombol WA/telepon
  tap kartu ──────► DetailCabangScreen (/cabang/detail)
                      - info cabang + tombol kontak
                      - Jadwal Operasional (jam buka/tutup per hari,
                        atau "Tutup" jika hari libur rutin)
                      - Hari Libur Khusus (tanggal + deskripsi)
```

---

## 8. History Flow (Service & Pembelian)

```
HistoryServiceScreen (/history/service)
  filter chip: Semua | Selesai | Dibatalkan
  tiap kartu: kode transaksi, status servis & pembayaran, tanggal,
              tenant/cabang, kendaraan, total biaya
  tap ──────► HistoryServiceDetailScreen (/history/service/detail)
                - rincian jasa (mekanik, satuan) & sparepart
                - foto kendaraan
                - rincian pembayaran (subtotal, diskon, pajak, fee platform,
                  total, metode bayar, kembalian)
                - jika status DONE → tombol "Beri Feedback"/"Lihat Feedback"
                  → FeedbackCreateScreen / FeedbackDetailScreen

HistoryPenjualanScreen (/history/penjualan)
  daftar faktur pembelian sparepart/barang
  tap ──────► HistoryPenjualanDetailScreen (/history/penjualan/detail)
                - daftar item + rincian finansial lengkap
                  (subtotal, diskon%, promo, pajak%, fee platform,
                  pembulatan, total akhir, metode bayar, kembalian, catatan)
```

---

## 9. Feedback Flow

```
FeedbackCreateScreen (/feedback/create, param: transaksiId)
  - rating bintang (1–5) per kategori (mis. kualitas servis, keramahan, dll)
  - komentar opsional
  - submit ──► FeedbackDetailScreen (read-only, pushReplacement)

FeedbackDetailScreen (/feedback/detail, param: transaksiId)
  - tampilkan rating & komentar milik customer
  - status feedback: OPEN / RESOLVED / CLOSED
  - tanggapan cabang (jika ada) — pull to refresh untuk cek balasan baru
```

---

## 10. Reminder Flow

```
ReminderScreen (/reminder)
  daftar part/servis yang perlu diganti, dihitung dari threshold KM & tanggal:
    - Aman
    - Segera Service
    - Terlambat Service
  tiap item ada 2 aksi:
    - "Abaikan"       → dismiss, hilang dari list
    - "Sudah Diganti" → tandai selesai, hilang dari list
```

---

## 11. Notifikasi Flow

```
NotificationScreen (/notifications)
  inbox infinite scroll (10/page), dikategorikan:
    Antrian | Booking | Service | Reminder | Promo | Pembayaran
  item belum dibaca → dot merah, tap = mark as read (optimistic update)
  juga didorong oleh FCM push:
    - app di foreground → SnackBar dengan aksi "Lihat"
    - tap notifikasi (foreground/cold-start):
        tipe ANTRIAN* → langsung ke /antrian
        tipe lain     → ke /notifications
```

---

## 12. Promo Flow

```
PromoListScreen (/promo)
  filter chip cabang ("Semua Cabang" default)
  tiap kartu: jenis benefit (diskon %/nominal, servis/produk gratis,
              poin reward), kode promo, masa berlaku, sisa kuota
```

---

## 13. Profile / Akun Flow

```
ProfileScreen (/profile, tab)
  header: avatar, nama, email, no HP
  kartu "Bengkel Aktif" → buka tenant switcher

  Grup Akun:
    - Profil Saya         → /profile/saya         (read-only detail diri)
    - Kendaraan Saya      → /profile/vehicles      (list kendaraan;
                              *masih pakai MockVehicleRepository, belum
                              terhubung API asli; tombol tambah kendaraan
                              masih dinonaktifkan)
    - Membership Bengkel  → /profile/membership    (list semua tenant yang
                              diikuti, status aktif/nonaktif, tombol
                              "Jadikan Tenant Aktif")

  Grup Pengaturan:
    - Notifikasi & Keamanan → /profile/settings
        - toggle notifikasi Booking/Promo/Reminder (*masih UI-only,
          belum tersimpan ke backend)
        - toggle "Login dengan Biometrik" — aktifkan: prompt biometrik +
          konfirmasi password → simpan kredensial di secure storage;
          nonaktifkan: hapus kredensial tersimpan
    - Ubah Password → /profile/change-password
        (*saat ini masih simulasi delay, belum terhubung API asli)
    - Kebijakan Privasi → stub (belum ada halaman)

  Logout → hapus session + FCM token → kembali ke /login
```

---

## 14. Ringkasan Fitur Utama

| Fitur | Deskripsi Singkat | Status |
|---|---|---|
| Auth (login/register/lupa password) | Login email/HP + password, opsi biometrik; register perlu kode langganan tenant | Login/Register aktif; Lupa Password stub |
| Multi-tenant switching | Satu akun bisa jadi member banyak bengkel, switch tanpa logout | Aktif |
| Booking service | Wizard 3 langkah pilih cabang → tanggal → konfirmasi | Aktif |
| Check-in QR + GPS | Scan QR di cabang + validasi lokasi GPS saat check-in booking | Aktif |
| Antrian real-time | Tiket antrian & status live (WAITING→CALLING→ON_PROGRESS→DONE) | Aktif |
| Riwayat service & pembelian | Detail transaksi lengkap dgn rincian biaya | Aktif |
| Feedback servis | Rating multi-kategori + komentar + tanggapan cabang | Aktif |
| Reminder maintenance | Peringatan servis berkala berbasis KM/tanggal | Aktif |
| Notifikasi (push + inbox) | FCM push + inbox kategori, mark-as-read | Aktif |
| Promo | List promo per cabang dgn kuota & masa berlaku | Aktif |
| Info cabang | Alamat, kontak, jam operasional, hari libur | Aktif |
| Kendaraan saya | List kendaraan customer | Data mock, belum API asli |
| Ubah password | Form ganti password | Belum terhubung API |
| Pengaturan notifikasi | Toggle preferensi notifikasi | UI-only, belum tersimpan backend |
| Login sosial | Tombol login via sosial media | Stub, belum aktif |
| Kebijakan privasi | Halaman kebijakan privasi | Belum dibuat |

---

## 15. Catatan Teknis Penting

- Semua provider data yang tenant-scoped otomatis refetch saat `activeTenant.id` berubah — tidak perlu invalidate manual di kebanyakan screen.
- Session tidak full-restore dari secure storage saat cold start (hanya token mentah) — perlu verifikasi ulang bila ingin auto-login penuh tanpa splash selalu ke `/login`.
- `MyVehiclesScreen` masih pakai `MockVehicleRepository`, bukan API asli — perlu diselesaikan sebelum rilis produksi jika fitur kendaraan krusial.
- `ChangePasswordScreen` dan toggle notifikasi di `SettingsScreen` masih belum terhubung ke backend nyata.
