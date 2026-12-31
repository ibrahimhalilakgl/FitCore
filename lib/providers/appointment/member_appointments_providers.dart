// P-8.6 – Üyenin randevuları
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../models/appointment.dart';
import '../../repositories/appointment_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; kullanıcı bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

/// Oturumdaki üyenin bütün randevuları, yeniden eskiye; canlı dinlenir.
final myAppointmentsProvider = StreamProvider.autoDispose<List<Appointment>>((
  ref,
) {
  final (isKnown, userId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.id)),
  );
  if (!isKnown) return _pending();
  if (userId == null) return Stream.value(const []);
  return ref
      .watch(appointmentRepositoryProvider)
      .watchMemberAppointments(userId);
});

/// Salonun randevu iptal süresi (saat); salon bilgisi gelmediyse null.
final cancelHoursProvider = Provider.autoDispose<int?>(
  (ref) => ref.watch(
    currentGymProvider.select(
      (gym) => gym.value?.settings.appointmentCancelHours,
    ),
  ),
);

final memberAppointmentsControllerProvider =
    AsyncNotifierProvider<MemberAppointmentsController, void>(
      MemberAppointmentsController.new,
    );

class MemberAppointmentsController extends AsyncNotifier<void>
    with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
    // İptal süresi salon ayarından okunur.
    ref.listen(currentGymProvider, (_, _) {});
  }

  Future<bool> cancel(String appointmentId, String? reason) {
    return runAsActor((actor) {
      final gym = ref.read(currentGymProvider).value;
      if (gym == null) {
        throw const ValidationFailure('Salon bilgisi alınamadı.');
      }
      return ref
          .read(appointmentRepositoryProvider)
          .cancelByMember(
            actor: actor,
            appointmentId: appointmentId,
            cancelHours: gym.settings.appointmentCancelHours,
            reason: reason,
            now: DateTime.now(),
          );
    });
  }
}
