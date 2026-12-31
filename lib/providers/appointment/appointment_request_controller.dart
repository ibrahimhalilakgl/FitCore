// P-8.4 – Randevu talebi
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/slot_utils.dart';
import '../../models/trainer_profile.dart';
import '../../repositories/appointment_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

final appointmentRequestControllerProvider =
    AsyncNotifierProvider<AppointmentRequestController, void>(
      AppointmentRequestController.new,
    );

class AppointmentRequestController extends AsyncNotifier<void>
    with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
    // PT randevu modülünün açık olup olmadığı salon ayarından okunur.
    ref.listen(currentGymProvider, (_, _) {});
  }

  Future<bool> request({
    required TrainerProfile trainer,
    required TimeSlot slot,
    String? note,
  }) {
    return runAsActor((actor) {
      final gym = ref.read(currentGymProvider).value;
      return ref
          .read(appointmentRepositoryProvider)
          .requestAppointment(
            member: actor,
            trainer: trainer,
            slot: slot,
            memberNote: note,
            isModuleOpen: gym?.settings.modules.ptAppointments ?? true,
            now: DateTime.now(),
          );
    });
  }
}
