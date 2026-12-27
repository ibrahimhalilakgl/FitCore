// P-1.1, P-1.6 – Uygulama girişi: Firebase'i başlatır ve uygulamayı çalıştırır
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/utils/date_utils.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Eklentiler (Firebase) uygulama çizilmeden önce kullanılacağı için gerekir.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Ay ve gün adlarının Türkçe yazılabilmesi için tr_TR verisi bir kez yüklenir.
  await initializeDateFormatting(AppDateUtils.locale);
  // ProviderScope, bütün Riverpod provider'larının durumunu tutan köktür.
  runApp(const ProviderScope(child: YeniFitApp()));
}
