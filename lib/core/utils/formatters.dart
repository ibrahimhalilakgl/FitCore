// P-1.3 – Para, doluluk ve kalan süre biçimleri (docs/05, Bölüm 10)
import 'package:intl/intl.dart';

/// Biçimler cihazın diline göre değil her zaman Türkiye'ye göre üretilir.
abstract final class Formatters {
  static final NumberFormat _money = NumberFormat('#,##0.00', 'tr_TR');

  /// 1500 → "1.500,00 ₺"
  static String money(num amount) => '${_money.format(amount)} ₺';

  /// Salonda bulunan kişi sayısı ve kapasite: "34 / 100"
  static String occupancy(int current, int capacity) => '$current / $capacity';

  /// Üyeliğin bitişine kalan gün sayısından metin üretir. [days] sıfırsa
  /// üyelik bugün, eksi ise o kadar gün önce bitmiştir.
  static String remainingDays(int days) {
    if (days > 0) return '$days gün kaldı';
    if (days == 0) return 'Bugün bitiyor';
    return '${-days} gün önce bitti';
  }
}
