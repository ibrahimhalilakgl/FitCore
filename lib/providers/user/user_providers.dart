// P-3.2 – Oturumdaki kullanıcı, rolü, yetkileri ve salonu
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/permissions.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/gym.dart';
import '../../models/role.dart';
import '../../repositories/gym_repository.dart';
import '../../repositories/role_repository.dart';
import '../../repositories/user_repository.dart';
import '../auth/auth_providers.dart';

/// Oturumdaki kullanıcının `users` kaydı; canlı dinlenir. Oturum yoksa ya da
/// kayıt henüz oluşmadıysa null.
final currentUserProvider = StreamProvider<AppUser?>((ref) async* {
  final authUser = await ref.watch(authStateProvider.future);
  if (authUser == null) {
    yield null;
    return;
  }
  yield* ref.watch(userRepositoryProvider).watchUser(authUser.uid);
});

/// Kullanıcının rolüne ait `roles` kaydı; canlı dinlenir. Yalnızca rol kodu
/// değiştiğinde yeniden kurulur; profil düzenlemesi bu akışı etkilemez.
final currentRoleProvider = StreamProvider<Role?>((ref) async* {
  final roleCode = await ref.watch(
    currentUserProvider.selectAsync((user) => user?.role.value),
  );
  if (roleCode == null) {
    yield null;
    return;
  }
  yield* ref.watch(roleRepositoryProvider).watchRole(roleCode);
});

/// Kullanıcının etkin yetki kodları. Arayüzdeki bütün yetki kararları buna
/// göre verilir: menü öğeleri, rota erişimi ve PermissionGate. Kullanıcı ve
/// rol kayıtları canlı dinlendiği için rol ya da yetki değiştiğinde arayüz
/// yeniden giriş gerektirmeden güncellenir (FR-USR-07).
///
/// Platform yöneticisi, `roles` kaydı okunmadan tüm yetkilere sahip sayılır;
/// Security Rules'taki `can()` işleviyle aynı kuraldır.
final permissionsProvider = Provider<Set<String>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || !user.isActive) return const {};
  if (user.role == UserRole.superAdmin) return Permissions.all.toSet();
  final role = ref.watch(currentRoleProvider).value;
  if (role == null) return const {};
  return role.permissions.toSet();
});

/// Kullanıcının bağlı olduğu salon; canlı dinlenir. Salonsuz kullanıcıda
/// null. Tema rengi ve salon ayarları buradan gelir.
final currentGymProvider = StreamProvider<Gym?>((ref) async* {
  final gymId = await ref.watch(
    currentUserProvider.selectAsync((user) => user?.gymId),
  );
  if (gymId == null) {
    yield null;
    return;
  }
  yield* ref.watch(gymRepositoryProvider).watchGym(gymId);
});
