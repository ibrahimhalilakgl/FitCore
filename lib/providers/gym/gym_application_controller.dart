// P-5.1 – Salon başvurusu
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/gym_application.dart';
import '../../repositories/gym_application_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının salon başvurusu; canlı dinlenir, yoksa null.
final myGymApplicationProvider = StreamProvider<GymApplication?>((ref) {
  final (isKnown, uid) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.id)),
  );
  if (!isKnown) return _pending();
  if (uid == null) return Stream.value(null);
  return ref.watch(gymApplicationRepositoryProvider).watchApplication(uid);
});

final gymApplicationControllerProvider =
    AsyncNotifierProvider<GymApplicationController, void>(
      GymApplicationController.new,
    );

class GymApplicationController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> submit(GymApplicationInput input) {
    return runAsActor(
      (actor) => ref
          .read(gymApplicationRepositoryProvider)
          .submit(user: actor, input: input),
    );
  }

  Future<bool> resubmit(GymApplicationInput input) {
    return runAsActor(
      (actor) => ref
          .read(gymApplicationRepositoryProvider)
          .resubmit(user: actor, input: input),
    );
  }

  Future<bool> withdraw() {
    return runAsActor(
      (actor) => ref.read(gymApplicationRepositoryProvider).withdraw(actor.id),
    );
  }
}
