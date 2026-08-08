import 'package:intl/intl.dart';

/// Locale-aware formatting helpers (Indonesia).
class Formatters {
  Formatters._();

  static final NumberFormat _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _decimal = NumberFormat.decimalPattern('id_ID');

  static String rupiah(num value) => _rupiah.format(value);

  static String number(num value) => _decimal.format(value);

  /// e.g. "11 Jun 2026".
  static String date(DateTime date) =>
      DateFormat('d MMM yyyy', 'id_ID').format(date);

  /// e.g. "Kamis, 11 Juni 2026".
  static String dateFull(DateTime date) =>
      DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);

  /// e.g. "09:30" — always shown in device local time.
  static String time(DateTime date) =>
      DateFormat('HH:mm').format(date.toLocal());

  /// e.g. "11 Jun 2026 • 09:30".
  static String dateTime(DateTime date) =>
      '${Formatters.date(date)} • ${Formatters.time(date)}';

  /// Relative-ish chat timestamp.
  static String chatTime(DateTime date) {
    final now = DateTime.now();
    final isToday = now.year == date.year &&
        now.month == date.month &&
        now.day == date.day;
    if (isToday) return time(date);
    return DateFormat('d MMM', 'id_ID').format(date);
  }

  static String km(num value) => '${number(value)} km';

  /// Format durasi menit jadi label human-readable ("45 menit", "1 jam 30 menit").
  static String durasi(int? minutes) {
    final m = minutes ?? 0;
    if (m <= 0) return '-';
    final jam = m ~/ 60;
    final menit = m % 60;
    if (jam == 0) return '$menit menit';
    if (menit == 0) return '$jam jam';
    return '$jam jam $menit menit';
  }

  /// Format jarak meter jadi label ringkas ("850 m" / "1.2 km").
  static String distance(double meter) => meter < 1000
      ? '${meter.round()} m'
      : '${(meter / 1000).toStringAsFixed(1)} km';
}
