// P-5.3 – Salon listesi ve salona katılma
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/gym.dart';
import '../../repositories/gym_repository.dart';
import '../../repositories/user_repository.dart';
import '../user/actor_mixin.dart';

/// Salon listesinin süzgeci: ada göre arama ve şehir.
typedef GymListFilter = ({String search, String? city});

/// Etkin salonlar; süzgece göre getirilir.
final activeGymsProvider = FutureProvider.autoDispose
    .family<List<Gym>, GymListFilter>(
      (ref, filter) => ref
          .watch(gymRepositoryProvider)
          .fetchActiveGyms(search: filter.search, city: filter.city),
    );

final gymJoinControllerProvider =
    AsyncNotifierProvider<GymJoinController, void>(GymJoinController.new);

class GymJoinController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> join(String gymId) {
    return runAsActor(
      (actor) =>
          ref.read(userRepositoryProvider).joinGym(user: actor, gymId: gymId),
    );
  }
}
