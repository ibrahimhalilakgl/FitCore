// P-1.3 – Tohum renkten açık ve koyu tema üretimi (docs/05, Bölüm 2)
import 'package:material_ui/material_ui.dart';

import 'spacing.dart';

/// Uygulamanın teması tek bir tohum renkten üretilir. Tohum renk, kullanıcı
/// bir salona bağlıysa salonun tema rengi, değilse varsayılan renktir.
abstract final class AppTheme {
  static ThemeData light(Color seed) => _build(seed, Brightness.light);

  static ThemeData dark(Color seed) => _build(seed, Brightness.dark);

  static ThemeData _build(Color seed, Brightness brightness) {
    // Material 3, tohum renkten birbiriyle uyumlu bütün renk şemasını üretir.
    // "fidelity" çeşidi ana rengi tohum renge yakın tutar; varsayılan çeşit
    // renkleri soluklaştırdığı için salonların seçtiği renkler birbirine
    // benziyordu (prompt günlüğü G-017).
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Spacing.radius),
    );
    const buttonSize = Size(64, Spacing.minTouchTarget);

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: shape,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Spacing.radius),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Spacing.lg,
          vertical: Spacing.md,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buttonSize, shape: shape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: buttonSize, shape: shape),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: buttonSize),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}
