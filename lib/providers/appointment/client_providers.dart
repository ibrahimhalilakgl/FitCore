// P-8.7 – Öğrenciler
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/appointment.dart';
import '../../models/trainer_client.dart';
import '../../models/trainer_profile.dart';
import '../../repositories/appointment_repository.dart';
import '../../repositories/trainer_client_repository.dart';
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

/// Oturumdaki antrenörün etkin öğrencileri, ada göre; canlı dinlenir.
final myClientsProvider = StreamProvider.autoDispose<List<TrainerClient>>((
  ref,
) {
  final (isKnown, userId, _) = _watchMe(ref);
  if (!isKnown) return _pending();
  if (userId == null) return Stream.value(const []);
  return ref.watch(trainerClientRepositoryProvider).watchTrainerClients(userId);
});

/// Oturumdaki antrenör ile verilen üye arasındaki ilişki kaydı; yoksa null.
final clientLinkProvider = StreamProvider.autoDispose
    .family<TrainerClient?, String>((ref, memberId) {
      final (isKnown, userId, _) = _watchMe(ref);
      if (!isKnown) return _pending();
      if (userId == null) return Stream.value(null);
      return ref
          .watch(trainerClientRepositoryProvider)
          .watchLink(trainerId: userId, memberId: memberId);
    });

/// Oturumdaki antrenörün verilen öğrenciyle randevuları, yeniden eskiye.
final clientAppointmentsProvider = StreamProvider.autoDispose
    .family<List<Appointment>, String>((ref, memberId) {
      final (isKnown, userId, _) = _watchMe(ref);
      if (!isKnown) return _pending();
      if (userId == null) return Stream.value(const []);
      return ref
          .watch(appointmentRepositoryProvider)
          .watchAppointmentsBetween(trainerId: userId, memberId: memberId);
    });

/// Salon yöneticisinin gördüğü: salonundaki bir antrenörün etkin öğrencileri.
final gymTrainerClientsProvider = StreamProvider.autoDispose
    .family<List<TrainerClient>, String>((ref, trainerId) {
      final (isKnown, _, gymId) = _watchMe(ref);
      if (!isKnown) return _pending();
      if (gymId == null) return Stream.value(const []);
      return ref
          .watch(trainerClientRepositoryProvider)
          .watchGymTrainerClients(gymId: gymId, trainerId: trainerId);
    });

final clientsControllerProvider =
    AsyncNotifierProvider<ClientsController, void>(ClientsController.new);

class ClientsController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  /// İlişkiyi sonlandırır (antrenör ya da salon yöneticisi).
  Future<bool> endRelationship(String linkId) {
    return runAsActor(
      (_) => ref
          .read(trainerClientRepositoryProvider)
          .endRelationship(linkId: linkId, now: DateTime.now()),
    );
  }

  /// Salon yöneticisi bir üyeyi antrenöre öğrenci olarak atar.
  Future<bool> assign({
    required TrainerProfile trainer,
    required AppUser member,
  }) {
    return runAsActor(
      (actor) => ref
          .read(trainerClientRepositoryProvider)
          .assignClient(
            actor: actor,
            trainer: trainer,
            member: member,
            now: DateTime.now(),
          ),
    );
  }
}
