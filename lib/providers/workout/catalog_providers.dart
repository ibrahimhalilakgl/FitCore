// P-9.1 – Egzersiz kataloğu
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/exercise.dart';
import '../../repositories/exercise_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; kullanıcı bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki kullanıcının görebildiği egzersizler: ortak kayıtlar ve kendi
/// salonunun kayıtları; ada göre sıralı, canlı dinlenir.
final exerciseCatalogProvider = StreamProvider.autoDispose<List<Exercise>>((
  ref,
) {
  final (isKnown, gymId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
  );
  if (!isKnown) return _pending();
  return ref.watch(exerciseRepositoryProvider).watchCatalog(gymId: gymId);
});

final exerciseCatalogControllerProvider =
    AsyncNotifierProvider<ExerciseCatalogController, void>(
      ExerciseCatalogController.new,
    );

class ExerciseCatalogController extends AsyncNotifier<void> with ActorActions {
  static const String noCatalogMessage =
      'Egzersiz ekleyebileceğiniz bir katalog yok.';

  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  /// [exercise] kimliği boşsa yeni kayıt eklenir; değilse güncellenir. Yeni
  /// kayıt, kullanıcının yetkisine göre kendi salonuna ya da ortak kataloğa
  /// eklenir.
  Future<bool> save(Exercise exercise) {
    return runAsActor((actor) {
      final repository = ref.read(exerciseRepositoryProvider);
      if (exercise.id.isNotEmpty) return repository.updateExercise(exercise);
      final gymId = CatalogRules.gymIdForNewRecord(
        permissions: ref.read(permissionsProvider),
        userGymId: actor.gymId,
      );
      if (gymId == null) throw const ValidationFailure(noCatalogMessage);
      return repository.addExercise(
        actor: actor,
        exercise: exercise.copyWith(gymId: gymId),
      );
    });
  }

  /// Örnek ortak kataloğu yükler (yalnızca `catalog.manage_global`).
  Future<bool> seedSampleCatalog() {
    return runAsActor(
      (actor) =>
          ref.read(exerciseRepositoryProvider).seedSampleCatalog(actor: actor),
    );
  }
}
