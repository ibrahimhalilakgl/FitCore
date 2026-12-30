// P-5.5 – Salonlar: listeleme, askıya alma ve yeniden açma
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/gym.dart';
import '../../repositories/gym_repository.dart';
import '../../repositories/user_repository.dart';
import '../user/actor_mixin.dart';

/// Tüm salonlar (etkin ve askıda); ada göre aranır.
final allGymsProvider = FutureProvider.autoDispose.family<List<Gym>, String>(
  (ref, search) =>
      ref.watch(gymRepositoryProvider).fetchAllGyms(search: search),
);

/// Kimliği bilinen bir kullanıcının kaydı (salon yöneticisinin adı ve
/// e-postası için).
final userByIdProvider = StreamProvider.autoDispose.family<AppUser?, String>(
  (ref, uid) => ref.watch(userRepositoryProvider).watchUser(uid),
);

final gymsAdminControllerProvider =
    AsyncNotifierProvider<GymsAdminController, void>(GymsAdminController.new);

class GymsAdminController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> suspend(Gym gym) => _change(
    (actor) => ref.read(gymRepositoryProvider).suspend(actor: actor, gym: gym),
  );

  Future<bool> reactivate(Gym gym) => _change(
    (actor) =>
        ref.read(gymRepositoryProvider).reactivate(actor: actor, gym: gym),
  );

  Future<bool> _change(Future<void> Function(AppUser actor) action) async {
    final ok = await runAsActor(action);
    // Liste canlı değildir; işlemden sonra yeniden yüklenir.
    if (ok && ref.mounted) ref.invalidate(allGymsProvider);
    return ok;
  }
}
