// P-3.3, P-3.4, P-3.5 – Yönlendirici: 43 rota, rol kabukları ve erişim denetimi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';
import '../../providers/auth/auth_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../screens/admin/admin_shell.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/splash_screen.dart';
import '../../screens/common/placeholder_screen.dart';
import '../../screens/common/role_menu_screen.dart';
import '../../screens/common/role_navigation.dart';
import '../../screens/common/role_shell.dart';
import '../../screens/gym/gym_shell.dart';
import '../../screens/member/member_shell.dart';
import '../../screens/trainer/trainer_shell.dart';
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

// P-3.4: dört rolün gezinme tanımı.
const List<RoleNavigation> _navigations = [
  memberNavigation,
  trainerNavigation,
  gymNavigation,
  adminNavigation,
];

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  // Alt menüde sekme olan rotalar kabukların içinde, diğerleri kabuğun
  // dışında kayıtlıdır. Kabuğun dışındaki ekranlar alt menüsüz, geri okuyla
  // açılır (docs/05, Bölüm 3).
  final tabRoutes = {
    for (final navigation in _navigations)
      for (final tab in navigation.tabs) tab.route,
  };
  final router = GoRouter(
    initialLocation: Routes.splash.path,
    refreshListenable: refresh,
    redirect: (context, state) => guardRedirect(
      state: ref.read(guardStateProvider),
      location: state.uri.toString(),
    ),
    routes: [
      for (final navigation in _navigations) _shellRoute(navigation),
      for (final route in Routes.all)
        if (!tabRoutes.contains(route))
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

// P-3.4
/// Bir rolün alt menülü kabuğu: her sekme bir daldır ve kendi gezinme
/// geçmişini korur.
StatefulShellRoute _shellRoute(RoleNavigation navigation) {
  return StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) =>
        RoleShell(navigation: navigation, navigationShell: navigationShell),
    branches: [
      for (final tab in navigation.tabs)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: tab.route.path,
              name: tab.route.name,
              builder: (context, state) => tab.route == navigation.menuRoute
                  ? RoleMenuScreen(navigation: navigation)
                  : _screenFor(tab.route),
            ),
          ],
        ),
    ],
  );
}

/// Rotanın ekranı. Ekranı henüz yazılmamış rotalar yer tutucu gösterir.
Widget _screenFor(AppRoute route) {
  // P-3.5: kimlik doğrulama ekranları.
  if (route == Routes.splash) return const SplashScreen();
  if (route == Routes.login) return const LoginScreen();
  if (route == Routes.register) return const RegisterScreen();
  if (route == Routes.forgotPassword) return const ForgotPasswordScreen();
  return PlaceholderScreen(route: route);
}
