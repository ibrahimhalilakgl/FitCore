// P-5.2 – Tüm testler için ortak hazırlık
import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';
import 'package:yenifit/core/utils/date_utils.dart';

/// Flutter, `test/` altındaki her test dosyasını bu işlev üzerinden
/// çalıştırır. Uygulama açılırken `main.dart` içinde yapılan hazırlık burada
/// da yapılır: Türkçe ay ve gün adlarının verisi yüklenir. Böylece tarih
/// gösteren ekranların testleri ayrıca hazırlık gerektirmez.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await initializeDateFormatting(AppDateUtils.locale);
  await testMain();
}
