// P-4.4 – Antrenör yönetimi
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/trainer_profile.dart';
import '../../repositories/trainer_profile_repository.dart';
import '../../repositories/user_repository.dart';
import 'actor_mixin.dart';
import 'user_providers.dart';

/// Hiç değer yaymayan akış; salon bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının salonundaki etkin antrenörler; canlı dinlenir.
final gymTrainersProvider = StreamProvider<List<TrainerProfile>>((ref) {
  final (isKnown, gymId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
  );
  if (!isKnown) return _pending();
  if (gymId == null) return Stream.value(const []);
  return ref.watch(trainerProfileRepositoryProvider).watchGymTrainers(gymId);
});

/// "Antrenör ekle" için salonun üyeleri arasında arama.
final gymMemberSearchProvider = FutureProvider.autoDispose
    .family<List<AppUser>, String>((ref, search) async {
      final gymId = ref.watch(
        currentUserProvider.select((user) => user.value?.gymId),
      );
      if (gymId == null) return const [];
      return ref
          .watch(trainerProfileRepositoryProvider)
          .searchGymMembers(gymId: gymId, search: search);
    });

final trainersControllerProvider =
    AsyncNotifierProvider<TrainersController, void>(TrainersController.new);

class TrainersController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> assign(AppUser user) {
    return runAsActor(
      (actor) => ref
          .read(trainerProfileRepositoryProvider)
          .assignTrainer(actor: actor, user: user),
    );
  }

  /// Antrenörün güncel `users` kaydı okunur ve antrenörlükten çıkarılır.
  Future<bool> remove(String trainerId, {bool byPlatformAdmin = false}) {
    return runAsActor((actor) async {
      final trainer = await ref
          .read(userRepositoryProvider)
          .watchUser(trainerId)
          .first;
      if (trainer == null) return;
      await ref
          .read(trainerProfileRepositoryProvider)
          .removeTrainer(
            actor: actor,
            trainer: trainer,
            byPlatformAdmin: byPlatformAdmin,
          );
    });
  }
}
