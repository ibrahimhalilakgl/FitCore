// P-1.5 – Yükleniyor durumu
import 'package:material_ui/material_ui.dart';

/// Ortalanmış ilerleme göstergesi; verinin ilk yüklenişinde gösterilir.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
