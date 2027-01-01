// P-10.1 – Takviye kataloğu ve örnek katalogların yüklenmesi
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/supplement.dart';
import '../../repositories/exercise_repository.dart';
import '../../repositories/supplement_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Oturumdaki kullanıcının görebildiği takviyeler: ortak kayıtlar ve kendi
/// salonunun kayıtları; ada göre sıralı, canlı dinlenir.
final supplementCatalogProvider = StreamProvider.autoDispose<List<Supplement>>((
  ref,
) {
  final (isKnown, gymId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
  );
  if (!isKnown) return Stream<List<Supplement>>.multi((_) {});
  return ref.watch(supplementRepositoryProvider).watchCatalog(gymId: gymId);
});

final supplementCatalogControllerProvider =
    AsyncNotifierProvider<SupplementCatalogController, void>(
      SupplementCatalogController.new,
    );

class SupplementCatalogController extends AsyncNotifier<void>
    with ActorActions {
  static const String noCatalogMessage =
      'Takviye ekleyebileceğiniz bir katalog yok.';

  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  /// [supplement] kimliği boşsa yeni kayıt eklenir; değilse güncellenir.
  Future<bool> save(Supplement supplement) {
    return runAsActor((actor) {
      final repository = ref.read(supplementRepositoryProvider);
      if (supplement.id.isNotEmpty) {
        return repository.updateSupplement(supplement);
      }
      final gymId = CatalogRules.gymIdForNewRecord(
        permissions: ref.read(permissionsProvider),
        userGymId: actor.gymId,
      );
      if (gymId == null) throw const ValidationFailure(noCatalogMessage);
      return repository.addSupplement(
        actor: actor,
        supplement: supplement.copyWith(gymId: gymId),
      );
    });
  }
}

/// "Örnek kataloğu yükle": ortak egzersiz ve takviye kataloglarından boş
/// olanları örnek veriyle doldurur (docs/04, Bölüm 8).
final catalogSeedControllerProvider =
    AsyncNotifierProvider<CatalogSeedController, void>(
      CatalogSeedController.new,
    );

class CatalogSeedController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> seedSampleCatalogs() {
    return runAsActor((actor) async {
      final exercises = ref.read(exerciseRepositoryProvider);
      final supplements = ref.read(supplementRepositoryProvider);
      final hasExercises = await exercises.hasGlobalRecords();
      final hasSupplements = await supplements.hasGlobalRecords();
      if (hasExercises && hasSupplements) {
        throw const ValidationFailure(ExerciseRepository.alreadySeededMessage);
      }
      if (!hasExercises) await exercises.seedSampleCatalog(actor: actor);
      if (!hasSupplements) await supplements.seedSampleCatalog(actor: actor);
    });
  }
}
