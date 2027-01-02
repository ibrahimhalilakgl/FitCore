// P-13.3 – Antrenör ana sayfasının kart verileri
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_utils.dart';
import '../../core/utils/slot_utils.dart';
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../repositories/appointment_repository.dart';
import '../../repositories/trainer_client_repository.dart';
import '../../repositories/trainer_review_repository.dart';
import '../appointment/trainer_appointments_providers.dart';
import '../user/user_providers.dart';

/// Antrenörün bugünkü onaylı randevuları, saat sırasıyla.
final trainerTodayAppointmentsProvider =
    Provider.autoDispose<AsyncValue<List<Appointment>>>((ref) {
      return ref.watch(trainerAppointmentsProvider).whenData((items) {
        final now = DateTime.now();
        return [
          for (final item in items)
            if (item.status == AppointmentStatus.approved &&
                AppDateUtils.isSameDay(item.startAt, now))
              item,
        ]..sort((a, b) => a.startAt.compareTo(b.startAt));
      });
    });

/// İşaretlenmeyi bekleyen randevu sayısı: onaylı, saati geçmiş ve henüz
/// "Tamamlandı" ya da "Gelmedi" işaretlenmemiş.
// BR-APT-11
final trainerAwaitingOutcomeCountProvider =
    Provider.autoDispose<AsyncValue<int>>((ref) {
      return ref
          .watch(trainerAppointmentsProvider)
          .whenData(
            (items) => SlotUtils.trainerAgenda(
              items,
              DateTime.now(),
            ).awaitingOutcome.length,
          );
    });

/// Antrenörün yanıt bekleyen talep sayısı; toplama sorgusuyla okunur. Canlı
/// randevu listesindeki bekleyen talep sayısı değiştiğinde yeniden sayılır.
final trainerPendingRequestCountProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  ref.watch(
    trainerAppointmentsProvider.select(
      (value) => value.value
          ?.where((item) => item.status == AppointmentStatus.pending)
          .length,
    ),
  );
  final userId = await ref.watch(
    currentUserProvider.selectAsync((user) => user?.id),
  );
  if (userId == null) return 0;
  return ref
      .watch(appointmentRepositoryProvider)
      .countPendingRequests(trainerId: userId, now: DateTime.now());
});

/// Antrenörün etkin öğrenci sayısı; toplama sorgusuyla okunur.
final trainerActiveClientCountProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final userId = await ref.watch(
    currentUserProvider.selectAsync((user) => user?.id),
  );
  if (userId == null) return 0;
  return ref.watch(trainerClientRepositoryProvider).countActiveClients(userId);
});

/// Antrenörün puan özeti: ortalama ve değerlendirme sayısı.
final myRatingSummaryProvider = FutureProvider.autoDispose<RatingSummary>((
  ref,
) async {
  final (userId, gymId) = await ref.watch(
    currentUserProvider.selectAsync((user) => (user?.id, user?.gymId)),
  );
  if (userId == null || gymId == null) return (average: 0.0, count: 0);
  return ref
      .watch(trainerReviewRepositoryProvider)
      .fetchRatingSummary(gymId: gymId, trainerId: userId);
});
