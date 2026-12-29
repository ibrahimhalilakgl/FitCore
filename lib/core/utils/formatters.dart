// P-1.3, P-2.2, P-3.1 – Para, doluluk, kalan süre biçimleri, ad baş harfleri ve arama metni (docs/05, Bölüm 10)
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

  // P-2.2
  /// Ad ve soyadın baş harfleri: "ibrahim halil akgül" → "İA". Türkçedeki
  /// i/İ ve ı/I ayrımını korur. Ad boşsa "?" döner.
  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((word) => word.isEmpty);
    if (words.isEmpty) return '?';
    final first = _upperInitial(words.first);
    if (words.length == 1) return first;
    return first + _upperInitial(words.last);
  }

  // P-3.1
  /// Arama alanlarına (`fullNameLower`, `nameLower`) yazılan küçük harfli
  /// metin. Türkçe kurala göre çevirir: "I" → "ı", "İ" → "i". Dart'ın kendi
  /// `toLowerCase` işlevi bu iki harfi Türkçeye göre çevirmez.
  static String searchKey(String text) =>
      text.trim().replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

  static String _upperInitial(String word) {
    final letter = String.fromCharCode(word.runes.first);
    if (letter == 'i') return 'İ';
    if (letter == 'ı') return 'I';
    return letter.toUpperCase();
  }
}
