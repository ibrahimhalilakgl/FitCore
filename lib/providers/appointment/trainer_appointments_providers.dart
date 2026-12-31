// P-8.5 – Antrenörün randevuları
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/permissions.dart';
import '../../models/appointment.dart';
import '../../repositories/appointment_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; kullanıcı bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki antrenörün bütün randevuları, başlangıca göre; canlı dinlenir.
final trainerAppointmentsProvider =
    StreamProvider.autoDispose<List<Appointment>>((ref) {
      final (isKnown, userId) = ref.watch(
        currentUserProvider.select((user) => (user.hasValue, user.value?.id)),
      );
      if (!isKnown) return _pending();
      if (userId == null) return Stream.value(const []);
      return ref
          .watch(appointmentRepositoryProvider)
          .watchTrainerAppointments(userId);
    });

/// S24 açıldığında bir kez çalışır: başlangıç saati geçmiş bekleyen talepler
/// "Süresi içinde yanıtlanmadı" notuyla reddedilir. Ekran sonucunu beklemez.
// BR-APT-12
final expiredRequestsCleanupProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  if (!ref
      .watch(permissionsProvider)
      .contains(Permissions.appointmentRespond)) {
    return;
  }
  final actor = await ref.watch(currentUserProvider.future);
  if (actor == null) return;
  await ref
      .read(appointmentRepositoryProvider)
      .rejectExpiredRequests(actor: actor, now: DateTime.now());
});

final trainerAppointmentsControllerProvider =
    AsyncNotifierProvider<TrainerAppointmentsController, void>(
      TrainerAppointmentsController.new,
    );

class TrainerAppointmentsController extends AsyncNotifier<void>
    with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  AppointmentRepository get _repository =>
      ref.read(appointmentRepositoryProvider);

  Future<bool> approve(String appointmentId) {
    return runAsActor(
      (actor) => _repository.approve(
        actor: actor,
        appointmentId: appointmentId,
        now: DateTime.now(),
      ),
    );
  }

  Future<bool> reject(String appointmentId, String? note) {
    return runAsActor(
      (actor) => _repository.reject(
        actor: actor,
        appointmentId: appointmentId,
        responseNote: note,
      ),
    );
  }

  Future<bool> cancel(String appointmentId, String reason) {
    return runAsActor(
      (actor) => _repository.cancelByTrainer(
        actor: actor,
        appointmentId: appointmentId,
        reason: reason,
      ),
    );
  }

  Future<bool> markCompleted(String appointmentId) {
    return runAsActor(
      (_) => _repository.markCompleted(
        appointmentId: appointmentId,
        now: DateTime.now(),
      ),
    );
  }

  Future<bool> markNoShow(String appointmentId) {
    return runAsActor(
      (_) => _repository.markNoShow(
        appointmentId: appointmentId,
        now: DateTime.now(),
      ),
    );
  }
}
