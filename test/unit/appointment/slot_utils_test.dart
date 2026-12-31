// P-8.1 – Randevu saat hesaplarının testleri (AC-8.1 – AC-8.6)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/models/appointment.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/trainer_availability.dart';

TrainerAvailability availability(
  int weekday,
  String start,
  String end, {
  String id = 'a1',
  bool isActive = true,
}) => TrainerAvailability(
  id: id,
  gymId: 'g1',
  trainerId: 't1',
  weekday: weekday,
  startTime: start,
  endTime: end,
  isActive: isActive,
);

Appointment appointment(DateTime startAt, AppointmentStatus status) =>
    Appointment(
      id: 'r1',
      gymId: 'g1',
      trainerId: 't1',
      trainerName: 'Antrenör',
      memberId: 'u1',
      memberName: 'Üye',
      membershipId: 'm1',
      startAt: startAt,
      endAt: startAt.add(const Duration(hours: 1)),
      slotKey: SlotUtils.slotKeyFor(startAt),
      status: status,
    );

void main() {
  // 20 Ocak 2027 çarşambadır (haftanın 3. günü).
  final wednesday = DateTime(2027, 1, 20);
  final earlyMorning = DateTime(2027, 1, 20, 6);
  List<String> times(List<TimeSlot> slots) => [
    for (final slot in slots)
      '${slot.startAt.hour.toString().padLeft(2, '0')}:'
          '${slot.startAt.minute.toString().padLeft(2, '0')}',
  ];
  List<TimeSlot> generate({
    required List<TrainerAvailability> availabilities,
    int sessionMinutes = 60,
    Set<String> taken = const {},
    DateTime? now,
    DateTime? date,
  }) => SlotUtils.generateSlots(
    date: date ?? wednesday,
    availabilities: availabilities,
    sessionMinutes: sessionMinutes,
    takenSlotKeys: taken,
    now: now ?? earlyMorning,
  );

  test('AC-8.1 09:00–12:00 aralığı ve 60 dakikalık süreyle 09:00, 10:00, 11:00 '
      'üretilir', () {
    final slots = generate(availabilities: [availability(3, '09:00', '12:00')]);

    expect(times(slots), ['09:00', '10:00', '11:00']);
    expect(slots.first.endAt, DateTime(2027, 1, 20, 10));
    expect(slots.first.slotKey, SlotUtils.slotKeyFor(DateTime(2027, 1, 20, 9)));
  });

  test('AC-8.1 aralığa tam sığmayan son dilim atılır: 09:00–11:30 aralığında '
      '11:00 üretilmez', () {
    expect(
      times(generate(availabilities: [availability(3, '09:00', '11:30')])),
      ['09:00', '10:00'],
    );
    // 45 dakikalık süreyle 09:00–11:30: 09:00, 09:45, 10:30.
    expect(
      times(
        generate(
          availabilities: [availability(3, '09:00', '11:30')],
          sessionMinutes: 45,
        ),
      ),
      ['09:00', '09:45', '10:30'],
    );
    // Aralık bir ders süresinden kısaysa dilim üretilmez.
    expect(
      generate(availabilities: [availability(3, '09:00', '09:45')]),
      isEmpty,
    );
  });

  test('AC-8.1 yalnızca seçilen günün etkin aralıkları kullanılır; birden çok '
      'aralık saat sırasına dizilir', () {
    final slots = generate(
      availabilities: [
        availability(3, '17:00', '19:00', id: 'aksam'),
        availability(3, '09:00', '10:00', id: 'sabah'),
        availability(3, '13:00', '14:00', id: 'kapali', isActive: false),
        availability(4, '11:00', '12:00', id: 'persembe'),
      ],
    );

    expect(times(slots), ['09:00', '17:00', '18:00']);
    // Müsaitlik tanımlı olmayan günde boş saat yoktur.
    expect(
      generate(
        availabilities: [availability(3, '09:00', '12:00')],
        date: DateTime(2027, 1, 22),
      ),
      isEmpty,
    );
  });

  test('AC-8.2 kilit kaydı olan dilim listede yer almaz', () {
    final slots = generate(
      availabilities: [availability(3, '09:00', '12:00')],
      taken: {SlotUtils.slotKeyFor(DateTime(2027, 1, 20, 10))},
    );

    expect(times(slots), ['09:00', '11:00']);
  });

  test('AC-8.2 başlangıcı geçmiş dilimler listede yer almaz', () {
    final list = [availability(3, '09:00', '12:00')];

    expect(
      times(generate(availabilities: list, now: DateTime(2027, 1, 20, 9, 30))),
      ['10:00', '11:00'],
    );
    // Tam başlangıç anında o dilim artık istenemez.
    expect(
      times(generate(availabilities: list, now: DateTime(2027, 1, 20, 10))),
      ['11:00'],
    );
    expect(
      generate(availabilities: list, now: DateTime(2027, 1, 20, 12)),
      isEmpty,
    );
  });

  test('AC-8.2 randevu bugün ile bugün + 13 gün arasında istenebilir', () {
    final now = DateTime(2027, 1, 20, 15);

    expect(SlotUtils.isWithinBookingWindow(DateTime(2027, 1, 20), now), isTrue);
    expect(SlotUtils.isWithinBookingWindow(DateTime(2027, 2, 2), now), isTrue);
    expect(SlotUtils.isWithinBookingWindow(DateTime(2027, 2, 3), now), isFalse);
    expect(
      SlotUtils.isWithinBookingWindow(DateTime(2027, 1, 19), now),
      isFalse,
    );
  });

  test('AC-8.3 slotKeyFor aynı an için saat diliminden bağımsız aynı anahtarı '
      'üretir', () {
    final utc = DateTime.utc(2027, 1, 20, 7, 0);
    // Aynı anın İstanbul (+03:00) ve New York (−05:00) saatleriyle yazılışı.
    final istanbul = DateTime.parse('2027-01-20T10:00:00+03:00');
    final newYork = DateTime.parse('2027-01-20T02:00:00-05:00');

    expect(SlotUtils.slotKeyFor(utc), '202701200700');
    expect(SlotUtils.slotKeyFor(istanbul), '202701200700');
    expect(SlotUtils.slotKeyFor(newYork), '202701200700');
    // Cihazın yerel saatine çevrilmiş hâli de aynı anahtarı verir.
    expect(SlotUtils.slotKeyFor(utc.toLocal()), '202701200700');
    // Farklı dakika farklı anahtardır.
    expect(
      SlotUtils.slotKeyFor(DateTime.utc(2027, 1, 20, 7, 45)),
      '202701200745',
    );
    expect(
      SlotUtils.slotKeyFor(DateTime.utc(2027, 3, 5, 9, 5)),
      '202703050905',
    );
  });

  test('AC-8.4 çakışan müsaitlik aralığı reddedilir, bitişik aralık kabul '
      'edilir', () {
    final existing = [availability(3, '09:00', '12:00', id: 'mevcut')];
    bool overlaps(
      String start,
      String end, {
      int weekday = 3,
      String id = 'yeni',
    }) => SlotUtils.overlapsAvailability(
      availability(weekday, start, end, id: id),
      existing,
    );

    expect(overlaps('10:00', '11:00'), isTrue);
    expect(overlaps('08:00', '09:30'), isTrue);
    expect(overlaps('11:30', '13:00'), isTrue);
    expect(overlaps('08:00', '13:00'), isTrue);
    // Bitişik
    expect(overlaps('12:00', '14:00'), isFalse);
    expect(overlaps('07:00', '09:00'), isFalse);
    // Başka gün
    expect(overlaps('10:00', '11:00', weekday: 4), isFalse);
    // Düzenlenen aralık kendisiyle çakışmış sayılmaz.
    expect(overlaps('09:30', '12:30', id: 'mevcut'), isFalse);
  });

  test('AC-8.5 iptal süresi 12 saatken 13 saat kala iptal edilebilir, 11 saat '
      'kala edilemez', () {
    final start = DateTime(2027, 1, 21, 10);
    final approved = appointment(start, AppointmentStatus.approved);
    DateTime before(int hours) => start.subtract(Duration(hours: hours));

    expect(SlotUtils.canMemberCancel(approved, 12, before(13)), isTrue);
    expect(SlotUtils.canMemberCancel(approved, 12, before(11)), isFalse);
    // Tam sınırda kural reddeder (süre kesinlikle fazla olmalı).
    expect(SlotUtils.canMemberCancel(approved, 12, before(12)), isFalse);
    // İptal süresi 0 ise başlangıca kadar iptal edilebilir.
    expect(SlotUtils.canMemberCancel(approved, 0, before(1)), isTrue);
    expect(
      SlotUtils.canMemberCancel(
        appointment(start, AppointmentStatus.pending),
        12,
        before(13),
      ),
      isTrue,
    );
    for (final status in [
      AppointmentStatus.rejected,
      AppointmentStatus.cancelled,
      AppointmentStatus.completed,
      AppointmentStatus.noShow,
    ]) {
      expect(
        SlotUtils.canMemberCancel(appointment(start, status), 12, before(48)),
        isFalse,
        reason: status.value,
      );
    }
  });

  test('AC-8.5 tamamlandı ve gelmedi yalnızca başlangıç saati geldiyse '
      'işaretlenebilir', () {
    final start = DateTime(2027, 1, 21, 10);
    final approved = appointment(start, AppointmentStatus.approved);

    expect(
      SlotUtils.canMarkOutcome(
        approved,
        start.subtract(const Duration(minutes: 1)),
      ),
      isFalse,
    );
    expect(SlotUtils.canMarkOutcome(approved, start), isTrue);
    expect(
      SlotUtils.canMarkOutcome(approved, start.add(const Duration(hours: 3))),
      isTrue,
    );
    expect(
      SlotUtils.canMarkOutcome(
        appointment(start, AppointmentStatus.pending),
        start.add(const Duration(hours: 3)),
      ),
      isFalse,
    );
  });

  test(
    'AC-8.6 allowedTransitions yalnızca durum şemasındaki geçişleri verir',
    () {
      Set<AppointmentStatus> of(
        AppointmentStatus status,
        AppointmentActor actor,
      ) => SlotUtils.allowedTransitions(status, actor);

      expect(of(AppointmentStatus.pending, AppointmentActor.member), {
        AppointmentStatus.cancelled,
      });
      expect(of(AppointmentStatus.pending, AppointmentActor.trainer), {
        AppointmentStatus.approved,
        AppointmentStatus.rejected,
      });
      expect(
        of(AppointmentStatus.pending, AppointmentActor.gymManager),
        isEmpty,
      );
      expect(of(AppointmentStatus.approved, AppointmentActor.member), {
        AppointmentStatus.cancelled,
      });
      expect(of(AppointmentStatus.approved, AppointmentActor.trainer), {
        AppointmentStatus.cancelled,
        AppointmentStatus.completed,
        AppointmentStatus.noShow,
      });
      expect(of(AppointmentStatus.approved, AppointmentActor.gymManager), {
        AppointmentStatus.cancelled,
      });
      // Üye için approved → completed yoktur.
      expect(
        of(AppointmentStatus.approved, AppointmentActor.member),
        isNot(contains(AppointmentStatus.completed)),
      );
      // Son durumlardan hiçbir taraf çıkamaz.
      for (final status in [
        AppointmentStatus.rejected,
        AppointmentStatus.cancelled,
        AppointmentStatus.completed,
        AppointmentStatus.noShow,
      ]) {
        for (final actor in AppointmentActor.values) {
          expect(
            of(status, actor),
            isEmpty,
            reason: '${status.value} / ${actor.name}',
          );
        }
      }
    },
  );

  test('AC-8.6 açık randevu: bekleyen ya da onaylı ve gelecekteki', () {
    final now = DateTime(2027, 1, 20, 10);
    final future = now.add(const Duration(days: 1));
    final past = now.subtract(const Duration(hours: 1));

    expect(
      SlotUtils.isOpen(appointment(future, AppointmentStatus.pending), now),
      isTrue,
    );
    expect(
      SlotUtils.isOpen(appointment(future, AppointmentStatus.approved), now),
      isTrue,
    );
    expect(
      SlotUtils.isOpen(appointment(past, AppointmentStatus.approved), now),
      isFalse,
    );
    expect(
      SlotUtils.isOpen(appointment(future, AppointmentStatus.cancelled), now),
      isFalse,
    );
  });
}
