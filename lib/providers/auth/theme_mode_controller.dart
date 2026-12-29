// P-3.6 – Açık/koyu tema tercihi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/preferences_provider.dart';

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

/// Kullanıcının tema seçimi: sistem, açık ya da koyu. Seçim cihazda saklanır
/// ve uygulama yeniden açıldığında korunur; hesaba değil cihaza aittir.
class ThemeModeController extends Notifier<ThemeMode> {
  static const String storageKey = 'themeMode';

  @override
  ThemeMode build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(storageKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == stored,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> select(ThemeMode mode) async {
    state = mode;
    await ref.read(sharedPreferencesProvider).setString(storageKey, mode.name);
  }
}
