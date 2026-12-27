// P-1.3 – Hazır tema renkleri ve durum renkleri (docs/05, Bölüm 2.1 ve 2.2)
import 'package:material_ui/material_ui.dart';

/// Salon yöneticisinin seçebildiği hazır tema renklerinden biri.
class ThemeColorOption {
  const ThemeColorOption(this.name, this.hex, this.color);

  /// Arayüzde gösterilen Türkçe ad.
  final String name;

  /// `gyms.themeColor` alanına yazılan `#RRGGBB` değeri.
  final String hex;

  final Color color;
}

abstract final class ThemeColors {
  static const ThemeColorOption defaultOption = ThemeColorOption(
    'Turuncu',
    '#F4511E',
    Color(0xFFF4511E),
  );

  /// Sekiz hazır renk; ilki varsayılandır.
  static const List<ThemeColorOption> presets = [
    defaultOption,
    ThemeColorOption('Kırmızı', '#D32F2F', Color(0xFFD32F2F)),
    ThemeColorOption('Pembe', '#C2185B', Color(0xFFC2185B)),
    ThemeColorOption('Mor', '#7B1FA2', Color(0xFF7B1FA2)),
    ThemeColorOption('Lacivert', '#303F9F', Color(0xFF303F9F)),
    ThemeColorOption('Mavi', '#1976D2', Color(0xFF1976D2)),
    ThemeColorOption('Turkuaz', '#00897B', Color(0xFF00897B)),
    ThemeColorOption('Yeşil', '#388E3C', Color(0xFF388E3C)),
  ];

  /// Kayıttaki `#RRGGBB` değerini renge çevirir. Değer boşsa ya da hazır
  /// renklerden biri değilse varsayılan renk döner.
  static Color fromHex(String? hex) {
    if (hex == null) return defaultOption.color;
    final wanted = hex.trim().toUpperCase();
    for (final option in presets) {
      if (option.hex == wanted) return option.color;
    }
    return defaultOption.color;
  }

  /// Durum etiketinin [tone] anlamı için [brightness] temasında okunabilir
  /// zemin ve yazı rengi. Renk çiftlerinin kontrast oranı en az 4,5'tir.
  static StatusColors status(StatusTone tone, Brightness brightness) {
    final isLight = brightness == Brightness.light;
    switch (tone) {
      case StatusTone.positive:
        return isLight
            ? const StatusColors(Color(0xFFE8F5E9), Color(0xFF1B5E20))
            : const StatusColors(Color(0xFF1B5E20), Color(0xFFC8E6C9));
      case StatusTone.warning:
        return isLight
            ? const StatusColors(Color(0xFFFFF8E1), Color(0xFF7A4F01))
            : const StatusColors(Color(0xFF5C3D00), Color(0xFFFFE082));
      case StatusTone.info:
        return isLight
            ? const StatusColors(Color(0xFFE3F2FD), Color(0xFF0D47A1))
            : const StatusColors(Color(0xFF0D47A1), Color(0xFFBBDEFB));
      case StatusTone.negative:
        return isLight
            ? const StatusColors(Color(0xFFFFEBEE), Color(0xFFB71C1C))
            : const StatusColors(Color(0xFF7F1D1D), Color(0xFFFFCDD2));
      case StatusTone.neutral:
        return isLight
            ? const StatusColors(Color(0xFFEEEEEE), Color(0xFF424242))
            : const StatusColors(Color(0xFF424242), Color(0xFFE0E0E0));
    }
  }
}

/// Durum etiketlerinin beş anlamı (docs/05, Bölüm 2.2).
enum StatusTone {
  /// Olumlu (yeşil): "Etkin", "Onaylandı".
  positive,

  /// Bekliyor ya da dikkat (amber): "Bekliyor", "7 gün kaldı".
  warning,

  /// Bilgi (mavi): "Donduruldu", "Tamamlandı", "Taslak".
  info,

  /// Olumsuz (kırmızı): "Reddedildi", "Gelmedi", "Askıda".
  negative,

  /// Pasif (gri): "Süresi doldu", "Arşivlendi".
  neutral,
}

/// Bir durum etiketinin zemin ve yazı rengi.
class StatusColors {
  const StatusColors(this.background, this.foreground);

  final Color background;
  final Color foreground;
}
