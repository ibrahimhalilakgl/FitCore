// P-13.2 – Ana sayfaların ortak ve üyeye özgü kart verileri
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/membership_utils.dart';
import '../../core/utils/slot_utils.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/announcement.dart';
import '../../models/appointment.dart';
import '../../models/membership.dart';
import '../appointment/member_appointments_providers.dart';
import '../membership/my_membership_providers.dart';
import '../notification/announcement_providers.dart';
import '../workout/program_providers.dart';

/// Son duyuru: kullanıcının görebildiği duyurulardan yayın tarihi en yeni
/// olan; duyuru yoksa null. Sabitleme dikkate alınmaz.
final latestAnnouncementProvider =
    Provider.autoDispose<AsyncValue<Announcement?>>((ref) {
      return ref.watch(visibleAnnouncementsProvider).whenData((items) {
        Announcement? latest;
        for (final item in items) {
          if (latest == null || item.publishedAt.isAfter(latest.publishedAt)) {
            latest = item;
          }
        }
        return latest;
      });
    });

/// Üyenin geçerli (ya da dondurulmuş, ileri tarihli) üyeliği; yoksa null.
final myCurrentMembershipProvider =
    Provider.autoDispose<AsyncValue<Membership?>>((ref) {
      return ref
          .watch(myMembershipsProvider)
          .whenData(
            (items) => MembershipUtils.currentMembership(items, DateTime.now()),
          );
    });

/// Üyenin sıradaki randevusu: bekleyen ya da onaylı, gelecekteki en yakın
/// randevu; yoksa null.
final myNextAppointmentProvider =
    Provider.autoDispose<AsyncValue<Appointment?>>((ref) {
      return ref.watch(myAppointmentsProvider).whenData((items) {
        final upcoming = SlotUtils.memberAgenda(items, DateTime.now()).upcoming;
        return upcoming.isEmpty ? null : upcoming.first;
      });
    });

/// Bugünün antrenmanı: gün başlığı ve egzersiz sayısı.
typedef TodaysWorkout = ({int dayNumber, String dayTitle, int exerciseCount});

/// Üyenin etkin programındaki bugünün antrenmanı; etkin program yoksa null.
/// Antrenman kaydı (Ö2) bağlanana kadar son kaydedilen gün bilinmez; bu yüzden
/// programın ilk günü gösterilir.
// BR-WRK-12
final todaysWorkoutProvider = Provider.autoDispose<AsyncValue<TodaysWorkout?>>((
  ref,
) {
  final program = ref.watch(myActiveProgramProvider);
  if (program.hasError && !program.isLoading) {
    return AsyncError(program.error!, program.stackTrace ?? StackTrace.empty);
  }
  if (!program.hasValue) return const AsyncLoading();
  final active = program.requireValue;
  if (active == null) return const AsyncData(null);

  final rows = ref.watch(
    programRowsProvider((programId: active.id, memberId: active.memberId)),
  );
  if (rows.hasError && !rows.isLoading) {
    return AsyncError(rows.error!, rows.stackTrace ?? StackTrace.empty);
  }
  if (!rows.hasValue) return const AsyncLoading();
  final day = WorkoutUtils.todaysDayNumber(active.daysPerWeek, null);
  return AsyncData((
    dayNumber: day,
    dayTitle: WorkoutUtils.dayTitleOf(rows.requireValue, day) ?? 'Gün $day',
    exerciseCount: WorkoutUtils.rowsOfDay(rows.requireValue, day).length,
  ));
});
