// P-4.3 – Roller ve yetkiler
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/enums.dart';
import '../../models/role.dart';
import '../../repositories/role_repository.dart';
import '../../repositories/user_repository.dart';
import 'actor_mixin.dart';

/// Dört rol; canlı dinlenir. Başka bir yönetici yetkileri değiştirirse ekran
/// kendiliğinden güncellenir.
final rolesProvider = StreamProvider<List<Role>>(
  (ref) => ref.watch(roleRepositoryProvider).watchRoles(),
);

/// Bir roldeki kullanıcı sayısı (rol kartında gösterilir).
final roleUserCountProvider = FutureProvider.family<int, String>(
  (ref, roleCode) => ref
      .watch(userRepositoryProvider)
      .countByRole(UserRole.fromValue(roleCode)),
);

final rolesControllerProvider = AsyncNotifierProvider<RolesController, void>(
  RolesController.new,
);

class RolesController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> savePermissions(Role role, List<String> permissions) {
    return runAsActor(
      (actor) => ref
          .read(roleRepositoryProvider)
          .updatePermissions(
            actor: actor,
            role: role,
            permissions: permissions,
          ),
    );
  }

  Future<bool> resetToDefault(Role role) {
    return runAsActor(
      (actor) => ref
          .read(roleRepositoryProvider)
          .resetToDefault(actor: actor, role: role),
    );
  }
}
