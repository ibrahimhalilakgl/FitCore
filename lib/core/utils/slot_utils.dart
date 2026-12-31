// P-8.1 – Randevu saat hesapları: arayüzden ve Firebase'den bağımsız saf
// işlevler
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../models/trainer_availability.dart';
import 'gym_rules.dart';

/// Üretilen bir randevu dilimi: başlangıç, bitiş ve kilit anahtarı.
typedef TimeSlot = ({DateTime startAt, DateTime endAt, String slotKey});

/// Randevunun durumunu değiştirebilen taraflar.
enum AppointmentActor { member, trainer, gymManager }

/// Randevu saat hesapları. Her işlev "şimdi" değerini parametre olarak alır.
abstract final class SlotUtils {
  /// Randevu bugün ile bugün + 13 gün arasında istenebilir (14 gün).
  // BR-APT-02
  static const int bookingWindowDays = 14;

  /// Üyenin aynı anda olabilecek en fazla açık randevusu.
  // BR-APT-04
  static const int maxOpenAppointments = 5;

  /// Seçilen günün boş saatlerini üretir.
  ///
  /// [date] gününün haftanın gününe ait etkin aralıklar alınır; her aralık
  /// başından itibaren [sessionMinutes] kadar dilimlere bölünür (aralığa tam
  /// sığmayan son dilim atılır); kilit kaydı olan ([takenSlotKeys]) ve
  /// başlangıcı [now] anından sonra olmayan dilimler çıkarılır.
  // BR-APT-02
  static List<TimeSlot> generateSlots({
    required DateTime date,
    required Iterable<TrainerAvailability> availabilities,
    required int sessionMinutes,
    required Set<String> takenSlotKeys,
    required DateTime now,
  }) {
    if (sessionMinutes <= 0) return const [];
    final byKey = <String, TimeSlot>{};
    for (final availability in availabilities) {
      // Dart'ta da pazartesi 1, pazar 7'dir.
      if (!availability.isActive || availability.weekday != date.weekday) {
        continue;
      }
      final start = GymSettingsRules.minutesOf(availability.startTime);
      final end = GymSettingsRules.minutesOf(availability.endTime);
      if (start == null || end == null) continue;
      for (
        var minute = start;
        minute + sessionMinutes <= end;
        minute += sessionMinutes
      ) {
        final startAt = DateTime(
          date.year,
          date.month,
          date.day,
          minute ~/ 60,
          minute % 60,
        );
        if (!startAt.isAfter(now)) continue;
        final key = slotKeyFor(startAt);
        if (takenSlotKeys.contains(key)) continue;
        byKey[key] = (
          startAt: startAt,
          endAt: startAt.add(Duration(minutes: sessionMinutes)),
          slotKey: key,
        );
      }
    }
    return byKey.values.toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  /// Başlangıç zamanının UTC karşılığı, "yyyyMMddHHmm". Aynı an, cihazın saat
  /// dilimi ne olursa olsun aynı anahtarı üretir; kilit kaydının kimliği bu
  /// anahtarla kurulur.
  // BR-APT-05
  static String slotKeyFor(DateTime startAt) {
    final utc = startAt.toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${utc.year.toString().padLeft(4, '0')}${two(utc.month)}'
        '${two(utc.day)}${two(utc.hour)}${two(utc.minute)}';
  }

  /// [date] günü randevu istenebilecek aralıkta mı: bugün ile bugün + 13 gün.
  // BR-APT-02
  static bool isWithinBookingWindow(DateTime date, DateTime now) {
    final offset = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    return offset >= 0 && offset < bookingWindowDays;
  }

  /// [candidate] aralığı, aynı gündeki başka bir aralıkla çakışıyor mu.
  /// Bitişik aralıklar (biri bittiği anda diğeri başlıyor) çakışma sayılmaz.
  /// Düzenlenen aralık kendisiyle karşılaştırılmaz.
  // BR-APT-01
  static bool overlapsAvailability(
    TrainerAvailability candidate,
    Iterable<TrainerAvailability> others,
  ) {
    final start = GymSettingsRules.minutesOf(candidate.startTime);
    final end = GymSettingsRules.minutesOf(candidate.endTime);
    if (start == null || end == null) return false;
    return others.any((other) {
      if (other.id == candidate.id || other.weekday != candidate.weekday) {
        return false;
      }
      final otherStart = GymSettingsRules.minutesOf(other.startTime);
      final otherEnd = GymSettingsRules.minutesOf(other.endTime);
      if (otherStart == null || otherEnd == null) return false;
      return start < otherEnd && otherStart < end;
    });
  }

  /// Üye bu randevuyu iptal edebilir mi: randevu bekliyor ya da onaylı
  /// olmalı ve başlangıcına salonun iptal süresinden fazla zaman kalmalıdır.
  /// Aynı koşulu Security Rules da uygular.
  // BR-APT-10
  static bool canMemberCancel(
    Appointment appointment,
    int cancelHours,
    DateTime now,
  ) {
    return (appointment.status == AppointmentStatus.pending ||
            appointment.status == AppointmentStatus.approved) &&
        now.add(Duration(hours: cancelHours)).isBefore(appointment.startAt);
  }

  /// "Tamamlandı" ya da "Gelmedi" işaretlenebilir mi: randevu onaylı olmalı
  /// ve başlangıç saati gelmiş olmalıdır.
  // BR-APT-11
  static bool canMarkOutcome(Appointment appointment, DateTime now) {
    return appointment.status == AppointmentStatus.approved &&
        !now.isBefore(appointment.startAt);
  }

  /// [status] durumundaki randevuyu [actor] hangi durumlara geçirebilir
  /// (docs/04, Bölüm 5, randevu durum şeması).
  static Set<AppointmentStatus> allowedTransitions(
    AppointmentStatus status,
    AppointmentActor actor,
  ) {
    return switch ((status, actor)) {
      (AppointmentStatus.pending, AppointmentActor.member) => const {
        AppointmentStatus.cancelled,
      },
      (AppointmentStatus.pending, AppointmentActor.trainer) => const {
        AppointmentStatus.approved,
        AppointmentStatus.rejected,
      },
      (AppointmentStatus.approved, AppointmentActor.member) => const {
        AppointmentStatus.cancelled,
      },
      (AppointmentStatus.approved, AppointmentActor.trainer) => const {
        AppointmentStatus.cancelled,
        AppointmentStatus.completed,
        AppointmentStatus.noShow,
      },
      (AppointmentStatus.approved, AppointmentActor.gymManager) => const {
        AppointmentStatus.cancelled,
      },
      // Diğer durumlar son durumdur; hiçbir taraf değiştiremez.
      _ => const {},
    };
  }

  /// Randevu "açık" mı: bekliyor ya da onaylı ve başlangıcı gelecekte.
  // BR-APT-04
  static bool isOpen(Appointment appointment, DateTime now) {
    return (appointment.status == AppointmentStatus.pending ||
            appointment.status == AppointmentStatus.approved) &&
        appointment.startAt.isAfter(now);
  }
}
