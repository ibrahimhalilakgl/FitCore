// P-8.2 – Antrenör profili ve müsaitlik
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../models/enums.dart';
import '../../models/trainer_availability.dart';
import '../../models/trainer_profile.dart';
import '../../repositories/trainer_availability_repository.dart';
import '../../repositories/trainer_profile_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; kullanıcı bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının (bilgi geldi mi, kimliği, salonu).
(bool, String?, String?) _watchMe(Ref ref) => ref.watch(
  currentUserProvider.select(
    (user) => (user.hasValue, user.value?.id, user.value?.gymId),
  ),
);

/// Kimliği verilen antrenörün profili; canlı dinlenir.
final trainerProfileProvider = StreamProvider.autoDispose
    .family<TrainerProfile?, String>(
      (ref, trainerId) =>
          ref.watch(trainerProfileRepositoryProvider).watchProfile(trainerId),
    );

/// Kimliği verilen antrenörün müsaitlik aralıkları; canlı dinlenir.
final trainerAvailabilityProvider = StreamProvider.autoDispose
    .family<List<TrainerAvailability>, String>((ref, trainerId) {
      final (isKnown, _, gymId) = _watchMe(ref);
      if (!isKnown) return _pending();
      if (gymId == null) return Stream.value(const []);
      return ref
          .watch(trainerAvailabilityRepositoryProvider)
          .watchAvailability(gymId: gymId, trainerId: trainerId);
    });

/// Oturumdaki antrenörün kendi müsaitlik aralıkları.
final myAvailabilityProvider =
    StreamProvider.autoDispose<List<TrainerAvailability>>((ref) {
      final (isKnown, userId, gymId) = _watchMe(ref);
      if (!isKnown) return _pending();
      if (userId == null || gymId == null) return Stream.value(const []);
      return ref
          .watch(trainerAvailabilityRepositoryProvider)
          .watchAvailability(gymId: gymId, trainerId: userId);
    });

final trainerProfileControllerProvider =
    AsyncNotifierProvider<TrainerProfileController, void>(
      TrainerProfileController.new,
    );

class TrainerProfileController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> save({
    required List<Specialty> specialties,
    required int experienceYears,
    required bool isAcceptingClients,
    String? bio,
  }) {
    return runAsActor(
      (actor) => ref
          .read(trainerProfileRepositoryProvider)
          .updateOwnProfile(
            trainerId: actor.id,
            bio: bio,
            specialties: specialties,
            experienceYears: experienceYears,
            isAcceptingClients: isAcceptingClients,
          ),
    );
  }
}

final availabilityControllerProvider =
    AsyncNotifierProvider<AvailabilityController, void>(
      AvailabilityController.new,
    );

class AvailabilityController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
    // Ders süresi salon ayarından okunur.
    ref.listen(currentGymProvider, (_, _) {});
  }

  /// [id] verilirse o aralık güncellenir, verilmezse yeni aralık eklenir.
  Future<bool> save({
    required int weekday,
    required String startTime,
    required String endTime,
    required bool isActive,
    String? id,
  }) {
    return runAsActor((actor) {
      final gym = ref.read(currentGymProvider).value;
      final gymId = actor.gymId;
      if (gym == null || gymId == null) {
        throw const ValidationFailure('Salon bilgisi alınamadı.');
      }
      return ref
          .read(trainerAvailabilityRepositoryProvider)
          .save(
            availability: TrainerAvailability(
              id: id ?? '',
              gymId: gymId,
              trainerId: actor.id,
              weekday: weekday,
              startTime: startTime,
              endTime: endTime,
              isActive: isActive,
            ),
            sessionMinutes: gym.settings.sessionDurationMinutes,
          );
    });
  }

  Future<bool> delete(String availabilityId) {
    return runAsActor(
      (_) => ref
          .read(trainerAvailabilityRepositoryProvider)
          .delete(availabilityId),
    );
  }
}
