// P-5.4 – Salon ayarlarının kaydedilmesi
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/gym.dart';
import '../../repositories/gym_repository.dart';
import '../user/actor_mixin.dart';

final gymSettingsControllerProvider =
    AsyncNotifierProvider<GymSettingsController, void>(
      GymSettingsController.new,
    );

class GymSettingsController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> save(Gym gym) {
    return runAsActor(
      (_) => ref.read(gymRepositoryProvider).updateSettings(gym),
    );
  }
}
