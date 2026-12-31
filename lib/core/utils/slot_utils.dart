// P-8.1 – P-8.7 – Randevu saat hesapları ve doğrulayıcıları: arayüzden ve
// Firebase'den bağımsız saf işlevler
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../models/gym.dart';
import '../../models/trainer_availability.dart';
import '../../models/trainer_client.dart';
import '../../models/trainer_profile.dart';
import '../constants/app_strings.dart';
import 'formatters.dart';
import 'gym_rules.dart';
import 'validators.dart';

/// Üretilen bir randevu dilimi: başlangıç, bitiş ve kilit anahtarı.
typedef TimeSlot = ({DateTime startAt, DateTime endAt, String slotKey});

/// Antrenörün randevularının S24'teki bölümleri.
typedef TrainerAgenda = ({
  List<Appointment> requests,
  List<Appointment> upcoming,
  List<Appointment> awaitingOutcome,
  List<Appointment> past,
});

/// Üyenin randevularının S18'deki sekmeleri.
typedef MemberAgenda = ({List<Appointment> upcoming, List<Appointment> past});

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

  // P-8.5
  /// Antrenörün randevularını S24'ün bölümlerine ayırır: talepler (bekleyen,
  /// gelecekteki), yaklaşan (onaylı, gelecekteki), işaretlenmeyi bekleyen
  /// (onaylı, saati geçmiş) ve geçmiş (diğerleri, yeniden eskiye).
  static TrainerAgenda trainerAgenda(
    Iterable<Appointment> appointments,
    DateTime now,
  ) {
    final requests = <Appointment>[];
    final upcoming = <Appointment>[];
    final awaiting = <Appointment>[];
    final past = <Appointment>[];
    for (final appointment in appointments) {
      final isFuture = appointment.startAt.isAfter(now);
      switch (appointment.status) {
        case AppointmentStatus.pending when isFuture:
          requests.add(appointment);
        case AppointmentStatus.approved when isFuture:
          upcoming.add(appointment);
        case AppointmentStatus.approved:
          awaiting.add(appointment);
        default:
          past.add(appointment);
      }
    }
    int byStart(Appointment a, Appointment b) => a.startAt.compareTo(b.startAt);
    return (
      requests: requests..sort(byStart),
      upcoming: upcoming..sort(byStart),
      awaitingOutcome: awaiting..sort(byStart),
      past: past..sort((a, b) => byStart(b, a)),
    );
  }

  // P-8.6
  /// Üyenin randevularını S18'in sekmelerine ayırır: yaklaşan (bekleyen ya da
  /// onaylı, gelecekteki; en yakını üstte) ve geçmiş (diğerleri; yeniden
  /// eskiye).
  static MemberAgenda memberAgenda(
    Iterable<Appointment> appointments,
    DateTime now,
  ) {
    final upcoming = <Appointment>[];
    final past = <Appointment>[];
    for (final appointment in appointments) {
      (isOpen(appointment, now) ? upcoming : past).add(appointment);
    }
    return (
      upcoming: upcoming..sort((a, b) => a.startAt.compareTo(b.startAt)),
      past: past..sort((a, b) => b.startAt.compareTo(a.startAt)),
    );
  }

  /// Randevu "açık" mı: bekliyor ya da onaylı ve başlangıcı gelecekte.
  // BR-APT-04
  static bool isOpen(Appointment appointment, DateTime now) {
    return (appointment.status == AppointmentStatus.pending ||
            appointment.status == AppointmentStatus.approved) &&
        appointment.startAt.isAfter(now);
  }
}

// P-8.2
/// Antrenör profili, müsaitlik ve randevu formlarının doğrulayıcıları
/// (docs/modules/trainer-appointment.md, Bölüm 6).
abstract final class AppointmentValidators {
  /// Bir antrenörün seçebileceği en fazla uzmanlık alanı.
  static const int maxSpecialties = 5;

  static const String specialtiesMessage =
      'En fazla 5 uzmanlık alanı seçebilirsiniz.';
  static const String endBeforeStartMessage =
      'Bitiş, başlangıçtan sonra olmalıdır.';
  static const String overlapMessage =
      'Bu aralık, aynı gündeki başka bir aralıkla çakışıyor.';

  static String tooShortMessage(int sessionMinutes) =>
      'Aralık en az $sessionMinutes dakika olmalıdır.';

  static String? bio(String? value) => Validators.maxLength(value, 500);

  /// Deneyim yılı: 0–50, tam sayı.
  static String? experienceYears(String? value) {
    final error = Validators.numberRange(value, 0, 50);
    if (error != null) return error;
    return int.tryParse(value!.trim()) == null
        ? AppStrings.validationNumberRange('0', '50')
        : null;
  }

  static String? specialties(Iterable<Specialty> selected) =>
      selected.length > maxSpecialties ? specialtiesMessage : null;

  static String? note(String? value) => Validators.maxLength(value, 200);

  /// Müsaitlik aralığında hata varsa mesajını, yoksa null döndürür: bitiş
  /// başlangıçtan sonra olmalı, aralık en az bir ders süresi kadar uzun
  /// olmalı ve aynı gündeki başka bir aralıkla çakışmamalıdır.
  // BR-APT-01
  static String? availability({
    required TrainerAvailability candidate,
    required Iterable<TrainerAvailability> others,
    required int sessionMinutes,
  }) {
    final start = GymSettingsRules.minutesOf(candidate.startTime);
    final end = GymSettingsRules.minutesOf(candidate.endTime);
    if (start == null || end == null || end <= start) {
      return endBeforeStartMessage;
    }
    if (end - start < sessionMinutes) return tooShortMessage(sessionMinutes);
    if (SlotUtils.overlapsAvailability(candidate, others)) {
      return overlapMessage;
    }
    return null;
  }

  /// Haftanın gününün adı: 1 → "Pazartesi" … 7 → "Pazar".
  static String weekdayLabel(int weekday) =>
      GymHours.dayLabels[DayHours.weekdays[(weekday - 1) % 7]]!;
}

// P-8.3
/// Antrenör listesinin süzgeçleri.
abstract final class TrainerFilters {
  /// Antrenörleri ada göre (önek değil, içinde geçen metin) ve uzmanlığa göre
  /// süzer; sıra korunur. [specialty] null ise uzmanlığa bakılmaz.
  static List<TrainerProfile> apply(
    Iterable<TrainerProfile> trainers, {
    String search = '',
    Specialty? specialty,
  }) {
    final key = Formatters.searchKey(search);
    return [
      for (final trainer in trainers)
        if ((key.isEmpty || trainer.fullNameLower.contains(key)) &&
            (specialty == null || trainer.specialties.contains(specialty)))
          trainer,
    ];
  }

  // P-8.7
  /// Öğrencileri ada göre (içinde geçen metin) süzer; sıra korunur.
  static List<TrainerClient> clients(
    Iterable<TrainerClient> clients, {
    String search = '',
  }) {
    final key = Formatters.searchKey(search);
    return [
      for (final client in clients)
        if (key.isEmpty ||
            Formatters.searchKey(client.memberName).contains(key))
          client,
    ];
  }
}
