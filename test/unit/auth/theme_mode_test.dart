// P-3.6 – Tema tercihi ve sürüm bilgisinin testi (AC-3.16)
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yenifit/core/constants/app_constants.dart';
import 'package:yenifit/providers/auth/theme_mode_controller.dart';
import 'package:yenifit/services/preferences_provider.dart';

Future<ProviderContainer> _container() async {
  final preferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('AC-3.16 tema tercihi yokken sistem teması kullanılır', () async {
    SharedPreferences.setMockInitialValues({});

    final container = await _container();

    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  test(
    'AC-3.16 seçilen tema cihazda saklanır ve yeniden açılışta korunur',
    () async {
      SharedPreferences.setMockInitialValues({});
      final first = await _container();

      await first.read(themeModeProvider.notifier).select(ThemeMode.dark);
      expect(first.read(themeModeProvider), ThemeMode.dark);

      // Uygulamanın yeniden açılması: yeni bir kapsayıcı aynı depolamayı okur.
      final second = await _container();
      expect(second.read(themeModeProvider), ThemeMode.dark);

      await second.read(themeModeProvider.notifier).select(ThemeMode.light);
      final third = await _container();
      expect(third.read(themeModeProvider), ThemeMode.light);
    },
  );

  test('AC-3.16 depolamadaki tanınmayan değer sistem temasına düşer', () async {
    SharedPreferences.setMockInitialValues({'themeMode': 'mor'});

    final container = await _container();

    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  test('AC-3.16 Ayarlar ekranındaki sürüm pubspec.yaml ile aynıdır', () {
    final version = RegExp(
      r'^version: (\d+\.\d+\.\d+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);

    expect(AppConstants.appVersion, version);
  });
}
