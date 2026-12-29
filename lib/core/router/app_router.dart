// P-3.3 – Yönlendirici: 43 rota ve erişim denetimi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';
import '../../providers/auth/auth_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../screens/common/placeholder_screen.dart';
import 'route_guard.dart';
import 'route_names.dart';

/// Yönlendirme kararının dayandığı durum; oturum, kullanıcı kaydı ve
/// yetkilerden türetilir.
final guardStateProvider = Provider<GuardState>((ref) {
  final auth = ref.watch(authStateProvider);
  final user = ref.watch(currentUserProvider);
  final role = ref.watch(currentRoleProvider);
  final isSignedIn = auth.value != null;
  final record = user.value;

  // Oturum var ama kullanıcı kaydı henüz gelmediyse (ya da hiç yoksa)
  // açılış ekranında beklenir; kayıt yoksa orada yeniden oluşturulur.
  final userPending = isSignedIn && (user.isLoading || record == null);
  // Yetkiler rol kaydından geldiği için o da beklenir; platform yöneticisi
  // rol kaydına bağlı değildir.
  final rolePending =
      isSignedIn &&
      record != null &&
      record.isActive &&
      record.role != UserRole.superAdmin &&
      role.isLoading;

  return GuardState(
    isLoading: auth.isLoading || userPending || rolePending,
    isSignedIn: isSignedIn,
    user: isSignedIn ? record : null,
    permissions: ref.watch(permissionsProvider),
  );
});

/// Oturum, kullanıcı ya da yetki değiştiğinde yönlendiriciye haber verir;
/// yönlendirici o anki adres için kararı yeniden değerlendirir.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(guardStateProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  final router = GoRouter(
    initialLocation: Routes.splash.path,
    refreshListenable: refresh,
    redirect: (context, state) => guardRedirect(
      state: ref.read(guardStateProvider),
      location: state.uri.toString(),
    ),
    routes: [
      for (final route in Routes.all)
        GoRoute(
          path: route.path,
          name: route.name,
          builder: (context, state) => _screenFor(route),
        ),
    ],
  );
  ref.onDispose(router.dispose);
  ref.onDispose(refresh.dispose);
  return router;
});

/// Rotanın ekranı. Ekranı henüz yazılmamış rotalar yer tutucu gösterir.
Widget _screenFor(AppRoute route) => PlaceholderScreen(route: route);
