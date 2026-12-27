// P-1.3 – Boşluk sabitleri (docs/05, Bölüm 2.3)

/// Arayüzde yalnızca bu boşluk değerleri kullanılır; ekranlara düz sayı
/// yazılmaz. Böylece bütün ekranlar aynı ritimde görünür.
abstract final class Spacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Ekran kenar boşluğu.
  static const double screen = lg;

  /// Kart iç boşluğu.
  static const double cardPadding = lg;

  /// Kart ve form alanı köşe yarıçapı.
  static const double radius = md;

  /// Dokunma hedeflerinin en küçük kenarı (NFR-07).
  static const double minTouchTarget = 48;
}
