// P-1.1 – Geçici uygulama girişi (asıl giriş ve app.dart P-1.6'da yazılır)
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const YeniFitApp());
}

/// Proje iskeletinin derlenip açıldığını göstermek için geçici kök bileşen.
class YeniFitApp extends StatelessWidget {
  const YeniFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'YeniFit',
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Center(child: Text('YeniFit'))),
    );
  }
}
