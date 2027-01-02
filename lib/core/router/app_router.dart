// P-3.3 – P-3.6, P-4.1 – P-4.4, P-5.1 – P-5.5 – Yönlendirici: 43 rota, rol kabukları ve erişim denetimi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/enums.dart';
import '../../providers/auth/auth_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../screens/admin/admin_shell.dart';
import '../../screens/admin/admin_home_screen.dart';
import '../../screens/admin/gym_applications_screen.dart';
import '../../screens/admin/gyms_screen.dart';
import '../../screens/admin/roles_screen.dart';
import '../../screens/admin/users_screen.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/splash_screen.dart';
import '../../screens/common/announcements_screen.dart';
import '../../screens/common/catalog_screen.dart';
import '../../screens/common/notifications_screen.dart';
import '../../screens/common/placeholder_screen.dart';
import '../../screens/common/profile_screen.dart';
import '../../screens/common/role_menu_screen.dart';
import '../../screens/common/role_navigation.dart';
import '../../screens/common/role_shell.dart';
import '../../screens/common/settings_screen.dart';
import '../../screens/gym/check_in_screen.dart';
import '../../screens/gym/gym_home_screen.dart';
import '../../screens/gym/gym_settings_screen.dart';
import '../../screens/gym/gym_shell.dart';
import '../../screens/gym/member_detail_screen.dart';
import '../../screens/gym/members_screen.dart';
import '../../screens/gym/membership_form_screen.dart';
import '../../screens/gym/packages_screen.dart';
import '../../screens/gym/reports_screen.dart';
import '../../screens/gym/trainers_screen.dart';
import '../../screens/member/appointments_screen.dart';
import '../../screens/member/gym_application_screen.dart';
import '../../screens/member/gym_detail_screen.dart';
import '../../screens/member/gym_list_screen.dart';
import '../../screens/member/measurements_screen.dart';
import '../../screens/member/member_home_screen.dart';
import '../../screens/member/membership_screen.dart';
import '../../screens/member/program_screen.dart';
import '../../screens/member/qr_screen.dart';
import '../../screens/member/supplement_plan_screen.dart';
import '../../screens/member/trainer_detail_screen.dart';
import '../../screens/member/trainers_screen.dart';
import '../../screens/member/member_shell.dart';
import '../../screens/trainer/appointments_screen.dart';
import '../../screens/trainer/availability_screen.dart';
import '../../screens/trainer/client_detail_screen.dart';
import '../../screens/trainer/clients_screen.dart';
import '../../screens/trainer/program_editor_screen.dart';
import '../../screens/trainer/supplement_plan_editor_screen.dart';
import '../../screens/trainer/trainer_home_screen.dart';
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
            builder: (context, state) => _screenFor(route, state),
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
                  : _screenFor(tab.route, state),
            ),
          ],
        ),
    ],
  );
}

/// Rotanın ekranı. Ekranı henüz yazılmamış rotalar yer tutucu gösterir.
Widget _screenFor(AppRoute route, GoRouterState state) {
  // P-3.5: kimlik doğrulama ekranları.
  if (route == Routes.splash) return const SplashScreen();
  if (route == Routes.login) {
    // P-3.6: pasif hesap nedeniyle dönüldüyse giriş ekranı nedeni gösterir.
    return LoginScreen(
      showInactiveNotice: state.uri.queryParameters['inactive'] == '1',
    );
  }
  if (route == Routes.register) return const RegisterScreen();
  if (route == Routes.forgotPassword) return const ForgotPasswordScreen();
  // P-3.6
  if (route == Routes.settings) return const SettingsScreen();
  // P-4.1
  if (route == Routes.profile) return const ProfileScreen();
  // P-9.1
  if (route == Routes.catalog) return const CatalogScreen();
  // P-12.2
  if (route == Routes.notifications) return const NotificationsScreen();
  // P-12.3
  if (route == Routes.announcements) return const AnnouncementsScreen();
  // P-4.2
  if (route == Routes.adminUsers) return const UsersScreen();
  // P-4.3
  if (route == Routes.adminRoles) return const RolesScreen();
  // P-4.4
  if (route == Routes.gymTrainers) return const TrainersScreen();
  // P-5.1
  if (route == Routes.gymApplication) return const GymApplicationScreen();
  // P-5.2
  if (route == Routes.adminApplications) return const GymApplicationsScreen();
  // P-8.2
  if (route == Routes.trainerAvailability) return const AvailabilityScreen();
  // P-10.3
  if (route == Routes.supplementPlanEditor) {
    return SupplementPlanEditorScreen(
      memberId: state.pathParameters['memberId'] ?? '',
      planId: state.pathParameters['planId'] ?? '',
    );
  }
  // P-9.3
  if (route == Routes.programEditor) {
    return ProgramEditorScreen(
      memberId: state.pathParameters['memberId'] ?? '',
      programId: state.pathParameters['programId'] ?? '',
    );
  }
  // P-8.7
  if (route == Routes.trainerClients) return const ClientsScreen();
  if (route == Routes.trainerClientDetail) {
    return ClientDetailScreen(memberId: state.pathParameters['memberId'] ?? '');
  }
  // P-8.5
  if (route == Routes.trainerAppointments) {
    return const TrainerAppointmentsScreen();
  }
  // P-5.4
  if (route == Routes.gymSettings) return const GymSettingsScreen();
  // P-6.2
  if (route == Routes.gymPackages) return const PackagesScreen();
  // P-6.3
  if (route == Routes.gymMembers) return const MembersScreen();
  // P-7.4
  if (route == Routes.gymCheckIn) return const CheckInScreen();
  // P-6.5
  if (route == Routes.gymMemberDetail) {
    return MemberDetailScreen(memberId: state.pathParameters['memberId'] ?? '');
  }
  // P-6.4
  if (route == Routes.membershipForm) {
    return MembershipFormScreen(
      memberId: state.pathParameters['memberId'] ?? '',
    );
  }
  // P-5.5
  if (route == Routes.adminGyms) return const GymsScreen();
  // P-13.2
  if (route == Routes.memberHome) return const MemberHomeScreen();
  // P-13.3
  if (route == Routes.trainerHome) return const TrainerHomeScreen();
  // P-13.4
  if (route == Routes.gymHome) return const GymHomeScreen();
  // P-13.6
  if (route == Routes.gymReports) return const GymReportsScreen();
  // P-13.5
  if (route == Routes.adminHome) return const AdminHomeScreen();
  // P-6.7
  if (route == Routes.membership) return const MembershipScreen();
  // P-7.3
  if (route == Routes.memberQr) return const QrScreen();
  // P-11.3
  if (route == Routes.memberMeasurements) {
    return const MemberMeasurementsScreen();
  }
  // P-10.4
  if (route == Routes.memberSupplements) {
    return const MemberSupplementPlanScreen();
  }
  // P-9.4
  if (route == Routes.memberProgram) return const MemberProgramScreen();
  // P-8.6
  if (route == Routes.memberAppointments) {
    return const MemberAppointmentsScreen();
  }
  // P-8.3
  if (route == Routes.trainerList) return const MemberTrainersScreen();
  if (route == Routes.trainerDetail) {
    return TrainerDetailScreen(
      trainerId: state.pathParameters['trainerId'] ?? '',
    );
  }
  // P-5.3
  if (route == Routes.gymList) return const GymListScreen();
  if (route == Routes.gymDetail) {
    return GymDetailScreen(gymId: state.pathParameters['gymId'] ?? '');
  }
  return PlaceholderScreen(route: route);
}
