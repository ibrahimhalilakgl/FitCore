// P-9.1 – S09 Katalog ekranı (egzersiz ve takviye sekmeleri)
import 'package:material_ui/material_ui.dart';

import '../../core/router/route_names.dart';
import '../../widgets/empty_state.dart';
import 'catalog_exercises_tab.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  static const List<String> tabLabels = ['Egzersizler', 'Takviyeler'];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabLabels.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(Routes.catalog.title),
          bottom: TabBar(
            tabs: [for (final label in tabLabels) Tab(text: label)],
          ),
        ),
        body: const SafeArea(
          child: TabBarView(
            children: [
              ExerciseCatalogTab(),
              // Takviye kataloğu P-10.1'de yazılacak.
              EmptyState(
                icon: Icons.hourglass_empty,
                title: 'Takviye kataloğu bu sekmede gösterilecek',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
