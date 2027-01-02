// P-1.3, P-8.3, P-10.3, P-13.5 – Tarih ve saat biçimleri (docs/05, Bölüm 10)
import 'package:intl/intl.dart';

/// Biçimler cihazın diline göre değil her zaman tr_TR'ye göre üretilir.
/// Uygulama açılırken tr_TR tarih verisi bir kez yüklenir (main.dart).
abstract final class AppDateUtils {
  static const String locale = 'tr_TR';

  /// 9 Aralık 2026
  static String date(DateTime value) =>
      DateFormat('d MMMM y', locale).format(value);

  /// 09.12.2026
  static String shortDate(DateTime value) =>
      DateFormat('dd.MM.yyyy', locale).format(value);

  // P-13.5
  /// Ara 2026 (grafik ekseninde ay)
  static String monthYear(DateTime value) =>
      DateFormat('MMM y', locale).format(value);

  // P-10.3
  /// "4 Ocak 2027 – 1 Mart 2027"; bitiş yoksa "Başlangıç: 4 Ocak 2027".
  static String range(DateTime start, DateTime? end) => end == null
      ? 'Başlangıç: ${date(start)}'
      : '${date(start)} – ${date(end)}';

  // P-8.3
  /// Çar 20 (gün seçici)
  static String dayChip(DateTime value) =>
      DateFormat('EEE d', locale).format(value);

  /// 20 Ocak Çar, 10:00
  static String dayTime(DateTime value) =>
      DateFormat('d MMMM EEE, HH:mm', locale).format(value);

  /// 14:30
  static String time(DateTime value) =>
      DateFormat('HH:mm', locale).format(value);

  /// 9 Aralık 14:30
  static String dateTime(DateTime value) =>
      DateFormat('d MMMM HH:mm', locale).format(value);

  /// Bildirim zamanı: "Az önce", "5 dk önce", "3 sa önce", "Dün", "3 Aralık".
  /// [now] yalnızca testlerde verilir.
  static String relative(DateTime value, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final difference = current.difference(value);
    if (difference.inMinutes < 1) return 'Az önce';
    if (difference.inMinutes < 60) return '${difference.inMinutes} dk önce';
    if (isSameDay(value, current)) return '${difference.inHours} sa önce';
    final yesterday = DateTime(current.year, current.month, current.day - 1);
    if (isSameDay(value, yesterday)) return 'Dün';
    final pattern = value.year == current.year ? 'd MMMM' : 'd MMMM y';
    return DateFormat(pattern, locale).format(value);
  }

  /// İki zaman aynı takvim gününde mi?
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
