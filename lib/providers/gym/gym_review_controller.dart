// P-5.2 – Salon başvurularının incelenmesi
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/enums.dart';
import '../../models/gym_application.dart';
import '../../repositories/gym_application_repository.dart';
import '../user/actor_mixin.dart';

/// Verilen durumdaki başvurular; canlı dinlenir.
final gymApplicationsProvider =
    StreamProvider.family<List<GymApplication>, ApplicationStatus>(
      (ref, status) =>
          ref.watch(gymApplicationRepositoryProvider).watchApplications(status),
    );

final gymReviewControllerProvider =
    AsyncNotifierProvider<GymReviewController, void>(GymReviewController.new);

class GymReviewController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> approve(GymApplication application) {
    return runAsActor(
      (actor) => ref
          .read(gymApplicationRepositoryProvider)
          .approve(actor: actor, application: application),
    );
  }

  Future<bool> reject(GymApplication application, String reason) {
    return runAsActor(
      (actor) => ref
          .read(gymApplicationRepositoryProvider)
          .reject(actor: actor, application: application, reason: reason),
    );
  }
}
