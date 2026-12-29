// P-3.6 – Cihazda saklanan tercihlere erişim
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cihazdaki küçük tercihlerin (tema seçimi) saklandığı yer. Örnek, uygulama
/// açılırken bir kez yüklenir ve main.dart içinde bu provider'a verilir;
/// böylece tercihler ilk karede hazırdır. Testlerde sahte değerlerle kurulur.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider, ProviderScope içinde gerçek örnekle '
    'değiştirilmelidir.',
  ),
);
