// P-1.1, P-1.6, P-3.3, P-3.6 – Uygulama girişi: Firebase'i başlatır ve uygulamayı çalıştırır
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/utils/date_utils.dart';
import 'firebase_options.dart';
import 'services/preferences_provider.dart';

Future<void> main() async {
  // Eklentiler (Firebase) uygulama çizilmeden önce kullanılacağı için gerekir.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Ay ve gün adlarının Türkçe yazılabilmesi için tr_TR verisi bir kez yüklenir.
  await initializeDateFormatting(AppDateUtils.locale);
  // P-3.6: cihazda saklanan tercihler (tema seçimi) ilk kareden önce yüklenir.
  final preferences = await SharedPreferences.getInstance();
  // ProviderScope, bütün Riverpod provider'larının durumunu tutan köktür.
  runApp(
    ProviderScope(
      // P-3.3: hata veren provider kendiliğinden yeniden denenmez; hata ekranda
      // gösterilir ve kullanıcı "Yeniden dene" ile kendisi dener.
      retry: (retryCount, error) => null,
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: const YeniFitApp(),
    ),
  );
}
