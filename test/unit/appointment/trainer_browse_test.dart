// P-8.3 – Antrenör süzgeçleri ve dolu saat sorgusu (AC-8.2, AC-8.18)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/date_utils.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/trainer_profile.dart';
import 'package:yenifit/repositories/appointment_repository.dart';

TrainerProfile profile(String name, List<Specialty> specialties) =>
    TrainerProfile(
      id: name,
      gymId: 'g1',
      userId: name,
      fullName: name,
      fullNameLower: name.toLowerCase(),
      specialties: specialties,
      experienceYears: 3,
      isAcceptingClients: true,
      isActive: true,
    );

void main() {
  final trainers = [
    profile('Ayşe Demir', [Specialty.strength, Specialty.mobility]),
    profile('Deniz Kara', [Specialty.cardio]),
    profile('Mert Aydemir', [Specialty.strength]),
  ];
  List<String> names({String search = '', Specialty? specialty}) => [
    for (final trainer in TrainerFilters.apply(
      trainers,
      search: search,
      specialty: specialty,
    ))
      trainer.fullName,
  ];

  test('AC-8.18 antrenörler ada göre aranır', () {
    expect(names(), ['Ayşe Demir', 'Deniz Kara', 'Mert Aydemir']);
    // Ad ya da soyadın içinde geçen metin; büyük-küçük harfe bakılmaz.
    expect(names(search: 'DEM'), ['Ayşe Demir', 'Mert Aydemir']);
    expect(names(search: 'deniz'), ['Deniz Kara']);
    expect(names(search: 'yok'), isEmpty);
  });

  test('AC-8.18 antrenörler uzmanlığa göre süzülür; arama ile birlikte '
      'uygulanır', () {
    expect(names(specialty: Specialty.strength), [
      'Ayşe Demir',
      'Mert Aydemir',
    ]);
    expect(names(specialty: Specialty.cardio), ['Deniz Kara']);
    expect(names(specialty: Specialty.rehabilitation), isEmpty);
    expect(names(search: 'mert', specialty: Specialty.strength), [
      'Mert Aydemir',
    ]);
    expect(names(search: 'mert', specialty: Specialty.cardio), isEmpty);
  });

  test('AC-8.2 dolu saatler: yalnızca o antrenörün, o salonun ve o günün '
      'kilit kayıtları gelir', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = AppointmentRepository(firestore);
    Future<void> lock(
      DateTime start, {
      String trainerId = 't1',
      String gymId = 'g1',
    }) {
      final key = SlotUtils.slotKeyFor(start);
      return firestore
          .collection('appointment_slots')
          .doc('${trainerId}_$key')
          .set({
            'gymId': gymId,
            'trainerId': trainerId,
            'memberId': 'u9',
            'appointmentId': 'r_$key',
            'slotKey': key,
            'startAt': Timestamp.fromDate(start),
          });
    }

    await lock(DateTime(2027, 1, 20, 10));
    await lock(DateTime(2027, 1, 20, 17));
    await lock(DateTime(2027, 1, 21, 10));
    await lock(DateTime(2027, 1, 19, 23));
    await lock(DateTime(2027, 1, 20, 11), trainerId: 't2');
    await lock(DateTime(2027, 1, 20, 12), gymId: 'g2');

    final keys = await repository
        .watchTakenSlotKeys(
          gymId: 'g1',
          trainerId: 't1',
          from: DateTime(2027, 1, 20),
          to: DateTime(2027, 1, 21),
        )
        .first;

    expect(keys, {
      SlotUtils.slotKeyFor(DateTime(2027, 1, 20, 10)),
      SlotUtils.slotKeyFor(DateTime(2027, 1, 20, 17)),
    });
  });

  test('AC-8.18 gün seçici ve gün-saat biçimleri', () {
    final date = DateTime(2027, 1, 20, 10);

    expect(AppDateUtils.dayChip(date), 'Çar 20');
    expect(AppDateUtils.dayTime(date), '20 Ocak Çar, 10:00');
  });
}
