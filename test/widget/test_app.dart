// P-1.5 – Widget testleri için ortak sarmalayıcı
import 'package:material_ui/material_ui.dart';

/// Test edilen bileşeni, tema ve yön bilgisi sağlayan en küçük uygulamanın
/// içine koyar.
Widget testApp(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: ThemeData(brightness: brightness),
    home: Scaffold(body: child),
  );
}
