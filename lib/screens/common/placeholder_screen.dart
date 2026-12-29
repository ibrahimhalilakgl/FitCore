// P-3.3 – Henüz yazılmamış ekranların yer tutucusu
import 'package:material_ui/material_ui.dart';

import '../../core/router/route_names.dart';
import '../../widgets/empty_state.dart';

/// Rotası kayıtlı ama içeriği henüz yazılmamış ekranlar için tek ortak
/// ekran. Her modül kendi kümesinde gerçek ekranını yazdığında yönlendiricide
/// bunun yerini alır.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.route});

  final AppRoute route;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(route.title)),
      body: SafeArea(
        child: EmptyState(
          icon: Icons.construction_outlined,
          title: route.title,
          description: 'Bu ekran henüz hazırlanmadı.',
        ),
      ),
    );
  }
}
