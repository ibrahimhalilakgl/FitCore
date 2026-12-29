// P-3.4 – Alt menülü rol kabuğu
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../providers/user/user_providers.dart';
import 'role_navigation.dart';

/// Bir rolün alt menülü kabuğu. Sekmelerin içeriği [navigationShell]
/// tarafından çizilir; her sekme kendi gezinme geçmişini korur. Kullanıcının
/// görmeye yetkili olmadığı sekmeler alt menüde yer almaz.
class RoleShell extends ConsumerWidget {
  const RoleShell({
    super.key,
    required this.navigation,
    required this.navigationShell,
  });

  final RoleNavigation navigation;
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    final user = ref.watch(currentUserProvider).value;
    final gym = ref.watch(currentGymProvider).value;
    final visible = visibleNavItems(
      navigation.tabs,
      permissions: permissions,
      hasGym: user?.gymId != null,
      gym: gym,
    );
    final current = navigation.tabs[navigationShell.currentIndex];
    final selected = visible.indexOf(current);

    _showAccessDeniedOnce(context);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        // Açık sekme artık görünür değilse (yetki az önce kaldırıldıysa)
        // ana sayfa seçili gösterilir.
        selectedIndex: selected < 0 ? 0 : selected,
        onDestinationSelected: (index) {
          final branch = navigation.tabs.indexOf(visible[index]);
          navigationShell.goBranch(
            branch,
            // Seçili sekmeye yeniden dokunmak o sekmenin ilk ekranına döner.
            initialLocation: branch == navigationShell.currentIndex,
          );
        },
        destinations: [
          for (final item in visible)
            NavigationDestination(icon: Icon(item.icon), label: item.label),
        ],
      ),
    );
  }

  /// Kullanıcı yetkisi olmayan bir ekrana gitmek istediyse yönlendirme onu
  /// ana sayfasına `?denied=1` ile getirir (docs/03, Bölüm 5). Mesaj bir kez
  /// gösterilir ve işaret adresten temizlenir.
  void _showAccessDeniedOnce(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    if (uri.queryParameters['denied'] != '1') return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(AppStrings.errorNoAccess)));
      context.go(uri.path);
    });
  }
}
