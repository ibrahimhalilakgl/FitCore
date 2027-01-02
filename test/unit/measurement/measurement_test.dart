// P-11.1, P-11.2, P-13.6 – Ölçüm hesapları ve repository'si (AC-11.1 – AC-11.3,
// AC-11.4, AC-11.7)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/measurement_utils.dart';
import 'package:yenifit/models/body_measurement.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/body_measurement_repository.dart';

import '../appointment/appointment_test_data.dart';

BodyMeasurement measurement(
  DateTime date,
  double weight, {
  String id = '',
  String memberId = 'u1',
  String recordedBy = 'u1',
  UserRole role = UserRole.member,
  double? bodyFat,
  double? waist,
  String? note,
}) => BodyMeasurement(
  id: id,
  memberId: memberId,
  measuredAt: date,
  weightKg: weight,
  bodyFatPercent: bodyFat,
  waistCm: waist,
  note: note,
  recordedBy: recordedBy,
  recordedByRole: role,
);

void main() {
  final now = DateTime(2027, 1, 20, 10);

  test('AC-11.2 chartPoints noktaları eskiden yeniye sıralar', () {
    final points = MeasurementUtils.chartPoints([
      measurement(DateTime(2027, 1, 15), 80),
      measurement(DateTime(2026, 12, 1), 84.5),
      measurement(DateTime(2027, 1, 1), 82),
    ], MeasurementMetric.weight);

    expect(points.map((p) => p.value).toList(), [84.5, 82, 80]);
    expect(points.first.date, DateTime(2026, 12, 1));
    expect(points.last.date, DateTime(2027, 1, 15));
  });

  test('AC-11.2 seçilen türün değeri olmayan ölçümler atlanır; aynı günün '
      'ölçümlerinin hepsi yer alır', () {
    final measurements = [
      measurement(DateTime(2027, 1, 1), 82, bodyFat: 22),
      measurement(DateTime(2027, 1, 8), 81),
      measurement(DateTime(2027, 1, 15, 9), 80, bodyFat: 20.5),
      measurement(DateTime(2027, 1, 15, 18), 80.4, bodyFat: 20.8),
    ];

    final fat = MeasurementUtils.chartPoints(
      measurements,
      MeasurementMetric.bodyFat,
    );
    final waist = MeasurementUtils.chartPoints(
      measurements,
      MeasurementMetric.waist,
    );

    expect(fat.map((p) => p.value).toList(), [22, 20.5, 20.8]);
    expect(waist, isEmpty);
    expect(
      MeasurementUtils.chartPoints(measurements, MeasurementMetric.weight),
      hasLength(4),
    );
  });

  test('AC-11.3 canModify yalnızca kaydı giren kullanıcı için true döner', () {
    final own = measurement(DateTime(2027, 1, 1), 82);
    final byTrainer = measurement(
      DateTime(2027, 1, 8),
      81,
      recordedBy: 't1',
      role: UserRole.trainer,
    );

    expect(MeasurementUtils.canModify(own, 'u1'), isTrue);
    expect(MeasurementUtils.canModify(own, 't1'), isFalse);
    // Üye antrenörünün girdiği ölçümü değiştiremez.
    expect(MeasurementUtils.canModify(byTrainer, 'u1'), isFalse);
    expect(MeasurementUtils.canModify(byTrainer, 't1'), isTrue);
    expect(MeasurementUtils.canModify(own, null), isFalse);
  });

  test('AC-11.3 kaydı kimin girdiği ekrandaki kullanıcıya göre yazılır', () {
    final own = measurement(DateTime(2027, 1, 1), 82);
    final byTrainer = measurement(
      DateTime(2027, 1, 8),
      81,
      recordedBy: 't1',
      role: UserRole.trainer,
    );

    // Üyenin ekranı
    expect(MeasurementUtils.recorderLabel(own, 'u1'), 'Siz');
    expect(MeasurementUtils.recorderLabel(byTrainer, 'u1'), 'Antrenörünüz');
    // Antrenörün ekranı
    expect(MeasurementUtils.recorderLabel(own, 't1'), 'Üye');
    expect(MeasurementUtils.recorderLabel(byTrainer, 't1'), 'Siz');
    expect(MeasurementUtils.recorderLabel(byTrainer, 't2'), 'Antrenör');
  });

  test('AC-11.1 ölçüm değerleri birimiyle ve ondalık virgülle yazılır', () {
    expect(MeasurementMetric.weight.format(72.5), '72,5 kg');
    expect(MeasurementMetric.weight.format(72), '72 kg');
    expect(MeasurementMetric.bodyFat.format(18.5), '%18,5');
    expect(MeasurementMetric.waist.format(94), '94 cm');
    final values = MeasurementUtils.valuesOf(
      measurement(DateTime(2027, 1, 1), 82, bodyFat: 22, waist: 90.5),
    );
    expect(values.map((v) => '${v.metric.label}: ${v.text}').toList(), [
      'Kilo: 82 kg',
      'Yağ oranı: %22',
      'Bel: 90,5 cm',
    ]);
    expect(MeasurementMetric.values.map((m) => m.label).toList(), [
      'Kilo',
      'Yağ oranı',
      'Kas kütlesi',
      'Göğüs',
      'Bel',
      'Kalça',
      'Kol',
      'Bacak',
    ]);
  });

  test('AC-11.1 ölçüm formu doğrulayıcıları', () {
    expect(MeasurementValidators.weight(''), 'Bu alan zorunludur.');
    expect(
      MeasurementValidators.weight('19,9'),
      'Değer 20 ile 300 arasında olmalıdır.',
    );
    expect(
      MeasurementValidators.weight('300,5'),
      'Değer 20 ile 300 arasında olmalıdır.',
    );
    expect(MeasurementValidators.weight('72,5'), isNull);
    expect(MeasurementValidators.weight('72.5'), isNull);
    expect(MeasurementValidators.bodyFat(''), isNull);
    expect(
      MeasurementValidators.bodyFat('1'),
      'Değer 2 ile 70 arasında olmalıdır.',
    );
    expect(
      MeasurementValidators.muscleMass('151'),
      'Değer 5 ile 150 arasında olmalıdır.',
    );
    expect(
      MeasurementValidators.circumference('9'),
      'Değer 10 ile 250 arasında olmalıdır.',
    );
    expect(MeasurementValidators.circumference('94'), isNull);
    expect(
      MeasurementValidators.note('a' * 201),
      'En fazla 200 karakter girebilirsiniz.',
    );
    expect(MeasurementValidators.date(null, now), 'Bu alan zorunludur.');
    expect(
      MeasurementValidators.date(DateTime(2027, 1, 21), now),
      'Ölçüm tarihi gelecekte olamaz.',
    );
    expect(MeasurementValidators.date(DateTime(2027, 1, 20, 23), now), isNull);
    expect(MeasurementValidators.date(DateTime(2026, 6, 1), now), isNull);
  });

  // P-11.2
  test('AC-11.7 eksende ilk ve son ölçümün tarihi her zaman yazar; araya '
      'sığdığı kadar etiket eşit aralıklarla girer', () {
    expect(MeasurementUtils.labelIndexes(2, 3), {0, 1});
    expect(MeasurementUtils.labelIndexes(3, 3), {0, 1, 2});
    expect(MeasurementUtils.labelIndexes(8, 3), {0, 4, 7});
    expect(MeasurementUtils.labelIndexes(9, 5), {0, 2, 4, 6, 8});
    // Çok dar ekranda da ilk ve son tarih yazar.
    expect(MeasurementUtils.labelIndexes(8, 0), {0, 7});
    expect(MeasurementUtils.labelIndexes(1, 3), {0});
    expect(MeasurementUtils.labelIndexes(0, 3), isEmpty);
  });

  // P-11.2
  test('AC-11.7 dikey eksenin aralığı yuvarlak seçilir ve yaklaşık dört çizgi '
      'verir', () {
    expect(MeasurementUtils.axisStep(81.6, 89.3), 2);
    expect(MeasurementUtils.axisStep(71, 73), 0.5);
    expect(MeasurementUtils.axisStep(20, 24.6), 1);
    expect(MeasurementUtils.axisStep(10, 50), 10);
    expect(MeasurementUtils.axisStep(50, 130), 20);
    expect(MeasurementUtils.axisStep(60, 1060), 200);
    expect(MeasurementUtils.axisStep(70, 70), 1);
    // P-13.6: sayım grafiklerinde adım 1'den küçük olmaz.
    expect(MeasurementUtils.axisStep(0, 1.15), 0.5);
    expect(MeasurementUtils.axisStep(0, 1.15, minStep: 1), 1);
    expect(MeasurementUtils.axisStep(0, 9.2, minStep: 1), 2);
    expect(MeasurementUtils.axisStep(0, 460, minStep: 1), 100);
  });

  // P-11.2
  test(
    'AC-11.4 ölçüm türünün doğrulayıcısı ve tarihe eklenen giriliş saati',
    () {
      expect(
        MeasurementValidators.forMetric(MeasurementMetric.weight)(''),
        'Bu alan zorunludur.',
      );
      for (final metric in MeasurementMetric.values.skip(1)) {
        expect(
          MeasurementValidators.forMetric(metric)(''),
          isNull,
          reason: metric.label,
        );
      }
      expect(
        MeasurementValidators.forMetric(MeasurementMetric.thigh)('300'),
        'Değer 10 ile 250 arasında olmalıdır.',
      );
      expect(
        MeasurementUtils.withTimeOf(
          DateTime(2027, 1, 18),
          DateTime(2027, 1, 20, 9, 30, 15),
        ),
        DateTime(2027, 1, 18, 9, 30, 15),
      );
    },
  );

  group('repository', () {
    late FakeFirebaseFirestore firestore;
    late BodyMeasurementRepository repository;

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repository = BodyMeasurementRepository(firestore);
      await seedTrainerGym(firestore);
      await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    });

    Matcher validation(String message) => throwsA(
      isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
    );

    test('AC-11.1 girilmeyen isteğe bağlı ölçüler kayıtta yer almaz ve '
        'okunurken boş gelir', () async {
      await repository.addMeasurement(
        actor: memberAli,
        memberId: 'u1',
        measurement: measurement(DateTime(2027, 1, 18), 72.5, note: '  '),
        now: now,
      );

      final data = (await firestore.collection('body_measurements').get())
          .docs
          .single
          .data();
      expect(data['memberId'], 'u1');
      expect(data['weightKg'], 72.5);
      expect(data['measuredAt'], Timestamp.fromDate(DateTime(2027, 1, 18)));
      expect(data['recordedBy'], 'u1');
      expect(data['recordedByRole'], 'member');
      for (final key in [
        'bodyFatPercent',
        'muscleMassKg',
        'chestCm',
        'waistCm',
        'hipCm',
        'armCm',
        'thighCm',
        'note',
        'gymId',
      ]) {
        expect(data.containsKey(key), isFalse, reason: key);
      }
      final read = (await repository.watchMeasurements('u1').first).single;
      expect(read.bodyFatPercent, isNull);
      expect(read.waistCm, isNull);
      expect(read.note, isNull);
    });

    test('AC-11.3 antrenörün eklediği ölçüm "trainer" olarak kaydedilir; '
        'öğrencisi olmayan üyeye ölçüm ekleyemez', () async {
      await repository.addMeasurement(
        actor: trainer,
        memberId: 'u1',
        measurement: measurement(
          DateTime(2027, 1, 19),
          73,
          bodyFat: 18.5,
          waist: 88,
        ),
        now: now,
      );

      final data = (await firestore.collection('body_measurements').get())
          .docs
          .single
          .data();
      expect(data['memberId'], 'u1');
      expect(data['recordedBy'], 't1');
      expect(data['recordedByRole'], 'trainer');
      expect(data['bodyFatPercent'], 18.5);
      expect(data['waistCm'], 88);

      await expectLater(
        repository.addMeasurement(
          actor: trainer,
          memberId: 'u9',
          measurement: measurement(DateTime(2027, 1, 19), 70),
          now: now,
        ),
        validation('Bu üye artık öğrenciniz değil.'),
      );
      await firestore.collection('trainer_clients').doc('t1_u1').update({
        'status': 'ended',
      });
      await expectLater(
        repository.addMeasurement(
          actor: trainer,
          memberId: 'u1',
          measurement: measurement(DateTime(2027, 1, 19), 70),
          now: now,
        ),
        validation('Bu üye artık öğrenciniz değil.'),
      );
      expect(
        (await firestore.collection('body_measurements').get()).docs,
        hasLength(1),
      );
    });

    test('AC-11.1 gelecekteki tarihle ölçüm eklenemez', () async {
      await expectLater(
        repository.addMeasurement(
          actor: memberAli,
          memberId: 'u1',
          measurement: measurement(DateTime(2027, 1, 21), 72),
          now: now,
        ),
        validation('Ölçüm tarihi gelecekte olamaz.'),
      );
      expect(
        (await firestore.collection('body_measurements').get()).docs,
        isEmpty,
      );
    });

    test('AC-11.1 ölçüm güncellenir: boşaltılan değer kayıttan silinir, sahibi '
        've kaydı giren değişmez; ölçüm silinir', () async {
      await repository.addMeasurement(
        actor: memberAli,
        memberId: 'u1',
        measurement: measurement(
          DateTime(2027, 1, 10),
          74,
          bodyFat: 20,
          waist: 90,
          note: 'Sabah aç',
        ),
        now: now,
      );
      final saved = (await repository.watchMeasurements('u1').first).single;

      await repository.updateMeasurement(
        measurement: BodyMeasurement(
          id: saved.id,
          memberId: 'baskasi',
          measuredAt: DateTime(2027, 1, 12),
          weightKg: 73.2,
          waistCm: 89,
          recordedBy: 'baskasi',
          recordedByRole: UserRole.trainer,
        ),
        now: now,
      );

      final data =
          (await firestore.collection('body_measurements').doc(saved.id).get())
              .data()!;
      expect(data['weightKg'], 73.2);
      expect(data['waistCm'], 89);
      expect(data['measuredAt'], Timestamp.fromDate(DateTime(2027, 1, 12)));
      expect(data.containsKey('bodyFatPercent'), isFalse);
      expect(data.containsKey('note'), isFalse);
      expect(data['memberId'], 'u1');
      expect(data['recordedBy'], 'u1');
      expect(data['recordedByRole'], 'member');

      await repository.deleteMeasurement(saved.id);
      expect(await repository.watchMeasurements('u1').first, isEmpty);
    });

    test(
      'AC-11.2 ölçümler yeniden eskiye gelir; başka üyenin ölçümü gelmez',
      () async {
        for (final (date, weight) in [
          (DateTime(2027, 1, 5), 75.0),
          (DateTime(2027, 1, 15), 73.0),
          (DateTime(2027, 1, 10), 74.0),
        ]) {
          await repository.addMeasurement(
            actor: memberAli,
            memberId: 'u1',
            measurement: measurement(date, weight),
            now: now,
          );
        }
        await firestore.collection('body_measurements').add({
          'memberId': 'u2',
          'measuredAt': Timestamp.fromDate(DateTime(2027, 1, 16)),
          'weightKg': 60,
          'recordedBy': 'u2',
          'recordedByRole': 'member',
        });

        final list = await repository.watchMeasurements('u1').first;

        expect(list.map((m) => m.weightKg).toList(), [73, 74, 75]);
      },
    );
  });
}
