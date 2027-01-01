// P-11.2 – Vücut ölçümü: listeleme ve işlemler
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/body_measurement.dart';
import '../../repositories/body_measurement_repository.dart';
import '../user/actor_mixin.dart';

/// Bir üyenin ölçümleri, yeniden eskiye; canlı dinlenir.
final measurementsProvider = StreamProvider.autoDispose
    .family<List<BodyMeasurement>, String>(
      (ref, memberId) => ref
          .watch(bodyMeasurementRepositoryProvider)
          .watchMeasurements(memberId),
    );

final measurementControllerProvider =
    AsyncNotifierProvider<MeasurementController, void>(
      MeasurementController.new,
    );

class MeasurementController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  BodyMeasurementRepository get _repository =>
      ref.read(bodyMeasurementRepositoryProvider);

  /// [memberId] için ölçüm ekler; kaydı giren oturumdaki kullanıcıdır.
  Future<bool> add({
    required String memberId,
    required BodyMeasurement measurement,
  }) {
    return runAsActor(
      (actor) => _repository.addMeasurement(
        actor: actor,
        memberId: memberId,
        measurement: measurement,
        now: DateTime.now(),
      ),
    );
  }

  Future<bool> saveChanges(BodyMeasurement measurement) {
    return runAsActor(
      (_) => _repository.updateMeasurement(
        measurement: measurement,
        now: DateTime.now(),
      ),
    );
  }

  Future<bool> delete(String measurementId) =>
      runAsActor((_) => _repository.deleteMeasurement(measurementId));
}
