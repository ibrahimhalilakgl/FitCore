// P-8.2 – Antrenör profili ve müsaitlik: doğrulayıcılar ve repository
// (AC-8.4, AC-8.17)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/trainer_availability.dart';
import 'package:yenifit/repositories/trainer_availability_repository.dart';
import 'package:yenifit/repositories/trainer_profile_repository.dart';

import 'appointment_test_data.dart';

TrainerAvailability range(
  int weekday,
  String start,
  String end, {
  String id = '',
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

void main() {
  late FakeFirebaseFirestore firestore;
  late TrainerAvailabilityRepository repository;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = TrainerAvailabilityRepository(firestore);
    await seedTrainerGym(firestore);
  });

  Matcher failsWith(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );
  Future<List<TrainerAvailability>> all() =>
      repository.watchAvailability(gymId: 'g1', trainerId: 't1').first;

  test('AC-8.17 müsaitlik doğrulaması: bitiş başlangıçtan sonra ve aralık en '
      'az bir ders süresi kadar olmalı', () {
    String? check(String start, String end, {int session = 60}) =>
        AppointmentValidators.availability(
          candidate: range(1, start, end),
          others: const [],
          sessionMinutes: session,
        );

    expect(check('09:00', '12:00'), isNull);
    expect(check('12:00', '09:00'), 'Bitiş, başlangıçtan sonra olmalıdır.');
    expect(check('09:00', '09:00'), 'Bitiş, başlangıçtan sonra olmalıdır.');
    expect(check('09:00', '09:45'), 'Aralık en az 60 dakika olmalıdır.');
    expect(check('09:00', '09:45', session: 45), isNull);
    expect(
      check('09:00', '10:00', session: 90),
      'Aralık en az 90 dakika olmalıdır.',
    );
  });

  test('AC-8.17 antrenör formu doğrulayıcıları ve gün adları', () {
    expect(
      AppointmentValidators.experienceYears('51'),
      'Değer 0 ile 50 arasında olmalıdır.',
    );
    expect(
      AppointmentValidators.experienceYears('2,5'),
      'Değer 0 ile 50 arasında olmalıdır.',
    );
    expect(AppointmentValidators.experienceYears('0'), isNull);
    expect(AppointmentValidators.experienceYears('50'), isNull);
    expect(
      AppointmentValidators.bio('a' * 501),
      'En fazla 500 karakter girebilirsiniz.',
    );
    expect(
      AppointmentValidators.note('a' * 201),
      'En fazla 200 karakter girebilirsiniz.',
    );
    expect(AppointmentValidators.specialties(Specialty.values.take(5)), isNull);
    expect(
      AppointmentValidators.specialties(Specialty.values.take(6)),
      'En fazla 5 uzmanlık alanı seçebilirsiniz.',
    );
    expect(AppointmentValidators.weekdayLabel(1), 'Pazartesi');
    expect(AppointmentValidators.weekdayLabel(7), 'Pazar');
  });

  test(
    'AC-8.17 aralık eklenir; liste güne ve saate göre sıralı gelir',
    () async {
      await repository.save(
        availability: range(3, '17:00', '19:00'),
        sessionMinutes: 60,
      );
      await repository.save(
        availability: range(1, '09:00', '12:00'),
        sessionMinutes: 60,
      );
      await repository.save(
        availability: range(3, '09:00', '11:00'),
        sessionMinutes: 60,
      );
      // Başka antrenörün aralığı listeye girmez.
      await seedAvailability(
        firestore,
        weekday: 1,
        start: '08:00',
        end: '09:00',
        trainerId: 't2',
      );

      final list = await all();

      expect(
        [
          for (final item in list)
            '${item.weekday} ${item.startTime}–${item.endTime}',
        ],
        ['1 09:00–12:00', '3 09:00–11:00', '3 17:00–19:00'],
      );
      final data =
          (await firestore
                  .collection('trainer_availability')
                  .doc(list.first.id)
                  .get())
              .data()!;
      expect(data['gymId'], 'g1');
      expect(data['trainerId'], 't1');
      expect(data['isActive'], isTrue);
    },
  );

  test('AC-8.4 aynı gündeki başka bir aralıkla çakışan aralık kaydedilmez; '
      'bitişik aralık kaydedilir', () async {
    await repository.save(
      availability: range(1, '09:00', '12:00'),
      sessionMinutes: 60,
    );

    await expectLater(
      repository.save(
        availability: range(1, '11:00', '13:00'),
        sessionMinutes: 60,
      ),
      failsWith('Bu aralık, aynı gündeki başka bir aralıkla çakışıyor.'),
    );
    await expectLater(
      repository.save(
        availability: range(1, '10:00', '09:00'),
        sessionMinutes: 60,
      ),
      failsWith('Bitiş, başlangıçtan sonra olmalıdır.'),
    );
    await expectLater(
      repository.save(
        availability: range(1, '13:00', '13:30'),
        sessionMinutes: 60,
      ),
      failsWith('Aralık en az 60 dakika olmalıdır.'),
    );
    await repository.save(
      availability: range(1, '12:00', '14:00'),
      sessionMinutes: 60,
    );
    await repository.save(
      availability: range(2, '10:00', '11:00'),
      sessionMinutes: 60,
    );

    expect(await all(), hasLength(3));
  });

  test('AC-8.17 aralık düzenlenir, kapatılır ve silinir', () async {
    await repository.save(
      availability: range(1, '09:00', '12:00'),
      sessionMinutes: 60,
    );
    await repository.save(
      availability: range(1, '14:00', '16:00'),
      sessionMinutes: 60,
    );
    final first = (await all()).first;

    // Kendi saatini değiştirmek çakışma sayılmaz.
    await repository.save(
      availability: range(1, '09:30', '12:30', id: first.id, isActive: false),
      sessionMinutes: 60,
    );
    // Öbür aralığın üstüne taşınamaz.
    await expectLater(
      repository.save(
        availability: range(1, '09:30', '15:00', id: first.id),
        sessionMinutes: 60,
      ),
      failsWith('Bu aralık, aynı gündeki başka bir aralıkla çakışıyor.'),
    );

    var list = await all();
    expect(list.first.startTime, '09:30');
    expect(list.first.endTime, '12:30');
    expect(list.first.isActive, isFalse);
    expect(list.first.trainerId, 't1');

    await repository.delete(first.id);
    list = await all();
    expect(list.single.startTime, '14:00');
  });

  test('AC-8.17 antrenör kendi profilinde yalnızca tanıtım alanlarını '
      'günceller; en fazla 5 uzmanlık seçilebilir', () async {
    final profiles = TrainerProfileRepository(firestore);

    await profiles.updateOwnProfile(
      trainerId: 't1',
      bio: ' 10 yıllık kuvvet antrenörü ',
      specialties: const [Specialty.strength, Specialty.muscleGain],
      experienceYears: 10,
      isAcceptingClients: false,
    );

    var data = (await firestore.collection('trainer_profiles').doc('t1').get())
        .data()!;
    expect(data['bio'], '10 yıllık kuvvet antrenörü');
    expect(data['specialties'], ['strength', 'muscle_gain']);
    expect(data['experienceYears'], 10);
    expect(data['isAcceptingClients'], isFalse);
    // Dokunulmayan alanlar
    expect(data['gymId'], 'g1');
    expect(data['isActive'], isTrue);
    expect(data['fullName'], 'Deniz Antrenör');

    await expectLater(
      profiles.updateOwnProfile(
        trainerId: 't1',
        specialties: Specialty.values.take(6).toList(),
        experienceYears: 10,
        isAcceptingClients: true,
      ),
      failsWith('En fazla 5 uzmanlık alanı seçebilirsiniz.'),
    );
    // Tanıtım yazısı boşaltılabilir.
    await profiles.updateOwnProfile(
      trainerId: 't1',
      bio: '  ',
      specialties: const [],
      experienceYears: 10,
      isAcceptingClients: true,
    );
    data = (await firestore.collection('trainer_profiles').doc('t1').get())
        .data()!;
    expect(data.containsKey('bio'), isFalse);
    expect(data['specialties'], isEmpty);

    final profile = await profiles.watchProfile('t1').first;
    expect(profile!.experienceYears, 10);
    expect(await profiles.watchProfile('yok').first, isNull);
  });
}
