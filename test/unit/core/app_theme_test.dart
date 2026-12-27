// P-1.3 – Tema üretiminin testi (AC-1.14)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/theme/app_theme.dart';
import 'package:yenifit/core/theme/theme_colors.dart';

void main() {
  test('AC-1.14 hazır renkler docs/05 teki sekiz renkle aynıdır', () {
    // docs/05 Bölüm 2.1'deki tablo: | Turuncu (varsayılan) | `#F4511E` |
    final documented = <String, String>{};
    for (final line in File('docs/05-ui-ux-guidelines.md').readAsLinesSync()) {
      final row = RegExp(
        r'^\| (\S+)(?: \(varsayılan\))? \| `(#[0-9A-F]{6})` \|$',
      ).firstMatch(line);
      if (row != null) documented[row.group(1)!] = row.group(2)!;
    }

    expect(documented, hasLength(8));
    expect({
      for (final option in ThemeColors.presets) option.name: option.hex,
    }, documented);
    expect(ThemeColors.defaultOption.hex, '#F4511E');
    for (final option in ThemeColors.presets) {
      expect(ThemeColors.fromHex(option.hex), option.color);
    }
  });

  test('AC-1.14 tanınmayan ya da boş renk değeri varsayılan renge düşer', () {
    expect(ThemeColors.fromHex(null), ThemeColors.defaultOption.color);
    expect(ThemeColors.fromHex('#123456'), ThemeColors.defaultOption.color);
    expect(ThemeColors.fromHex('#d32f2f'), const Color(0xFFD32F2F));
  });

  for (final option in ThemeColors.presets) {
    test('AC-1.14 ${option.name} rengiyle açık ve koyu tema üretilir', () {
      final light = AppTheme.light(option.color);
      final dark = AppTheme.dark(option.color);

      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.colorScheme.brightness, Brightness.light);
      expect(dark.colorScheme.brightness, Brightness.dark);
      expect(light.useMaterial3, isTrue);
      expect(dark.useMaterial3, isTrue);
      // Aynı tohumdan üretilen iki temanın ana rengi farklı tondadır.
      expect(light.colorScheme.primary, isNot(dark.colorScheme.primary));
    });
  }

  test('AC-1.14 beş durum anlamının açık ve koyu temada rengi vardır', () {
    for (final tone in StatusTone.values) {
      for (final brightness in Brightness.values) {
        final colors = ThemeColors.status(tone, brightness);
        expect(colors.background, isNot(colors.foreground));
      }
    }
  });
}
