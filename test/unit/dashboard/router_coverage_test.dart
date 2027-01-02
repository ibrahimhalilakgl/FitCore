// P-13.6 – Yönlendiricide yer tutucu ekran denetimi (AC-13.16)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/router/route_names.dart';

void main() {
  test('AC-13.16 yönlendiricide yer tutucu ekran kullanan birinci öncelikli '
      'ekran kalmamıştır', () {
    // Ekran kataloğu (docs/05, Bölüm 8): ekran numarası ve önceliği.
    final catalog = <String, String>{
      for (final match in RegExp(
        r'^\| (S\d+) \|[^|]*\|[^|]*\|[^|]*\|[^|]*\| (Ö\d)[^|]*\|',
        multiLine: true,
      ).allMatches(File('docs/05-ui-ux-guidelines.md').readAsStringSync()))
        match.group(1)!: match.group(2)!,
    };
    expect(catalog, hasLength(43));

    // Yönlendiricide ekranı yazılmış rotalar: `_screenFor` içinde adı geçenler.
    final router = File('lib/core/router/app_router.dart').readAsStringSync();
    final screens = router.substring(router.indexOf('Widget _screenFor'));
    final names = File('lib/core/router/route_names.dart').readAsStringSync();
    final declarations = {
      for (final match in RegExp(
        r"static const AppRoute (\w+) = AppRoute\(\s*'(S\d+)'",
      ).allMatches(names))
        match.group(2)!: match.group(1)!,
    };
    expect(declarations, hasLength(43));

    final placeholders = [
      for (final route in Routes.all)
        if (catalog.containsKey(route.screen) &&
            !RegExp('Routes\\.${declarations[route.screen]}\\b')
                .hasMatch(screens))
          route.screen,
    ];

    // Yer tutucuda kalan ekranların hepsi ikinci önceliklidir.
    expect([
      for (final screen in placeholders)
        if (catalog[screen] == 'Ö1') screen,
    ], isEmpty);
    // Kalan ikinci öncelikli ekran: S43 İşlem kayıtları.
    expect(placeholders, ['S43']);
  });
}
