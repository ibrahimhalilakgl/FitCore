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

/// Hiç değer yaymayan akış: bağlı olunan veri henüz gelmediyse provider
/// "yükleniyor" durumunda bekler.
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının `users` kaydı; canlı dinlenir. Oturum yoksa ya da
/// kayıt henüz oluşmadıysa null. Yalnızca oturumdaki kullanıcı değiştiğinde
/// yeniden kurulur.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final (isKnown, uid) = ref.watch(
    authStateProvider.select((auth) => (auth.hasValue, auth.value?.uid)),
  );
  if (!isKnown) return _pending();
  if (uid == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watchUser(uid);
});

/// Kullanıcının rolüne ait `roles` kaydı; canlı dinlenir. Yalnızca rol kodu
/// değiştiğinde yeniden kurulur; profil düzenlemesi bu akışı etkilemez.
final currentRoleProvider = StreamProvider<Role?>((ref) {
  final (isKnown, roleCode) = ref.watch(
    currentUserProvider.select(
      (user) => (user.hasValue, user.value?.role.value),
    ),
  );
  if (!isKnown) return _pending();
  if (roleCode == null) return Stream.value(null);
  return ref.watch(roleRepositoryProvider).watchRole(roleCode);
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
/// null. Tema rengi ve salon ayarları buradan gelir. Yalnızca kullanıcının
/// salonu değiştiğinde yeniden kurulur.
final currentGymProvider = StreamProvider<Gym?>((ref) {
  final (isKnown, gymId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
  );
  if (!isKnown) return _pending();
  if (gymId == null) return Stream.value(null);
  return ref.watch(gymRepositoryProvider).watchGym(gymId);
});
