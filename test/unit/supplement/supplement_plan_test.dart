// P-10.2 – Takviye planı: saf işlevler ve repository (AC-10.1 – AC-10.4)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/supplement_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/supplement_plan.dart';
import 'package:yenifit/repositories/supplement_plan_repository.dart';

import '../appointment/appointment_test_data.dart';

SupplementPlanItem item(
  String supplementId,
  SupplementTiming timing, {
  String? name,
  String dosage = 'Günde 1 ölçek',
  String? note,
}) => SupplementPlanItem(
  supplementId: supplementId,
  supplementName: name ?? supplementId,
  dosage: dosage,
  timing: timing,
  note: note,
);

void main() {
  final whey = item('s1', SupplementTiming.postWorkout, name: 'Whey Protein');
  final creatine = item(
    's2',
    SupplementTiming.morning,
    name: 'Kreatin',
    note: 'Bol suyla',
  );
  final omega = item('s3', SupplementTiming.withMeal, name: 'Omega 3');

  test('AC-10.1 kalemler modele ve modelden veriye dönüştürülürken eksiksiz ve '
      'aynı sırada kalır', () {
    final plan = SupplementPlan(
      id: 'pl1',
      gymId: 'g1',
      trainerId: 't1',
      trainerName: 'Deniz Antrenör',
      memberId: 'u1',
      memberName: 'Ali Kaya',
      title: 'Kas Kazanım Planı',
      items: [whey, creatine, omega],
      generalNote: 'Bol su için',
      startDate: DateTime(2027, 1, 4),
      status: PlanStatus.active,
    );

    final map = plan.toMap();
    final restored = SupplementPlan.fromMap('pl1', map);

    expect(map['items'], hasLength(3));
    expect((map['items'] as List).first, {
      'supplementId': 's1',
      'supplementName': 'Whey Protein',
      'dosage': 'Günde 1 ölçek',
      'timing': 'post_workout',
    });
    expect(restored.items.map((i) => i.supplementName).toList(), [
      'Whey Protein',
      'Kreatin',
      'Omega 3',
    ]);
    expect(restored.items[1].timing, SupplementTiming.morning);
    expect(restored.items[1].note, 'Bol suyla');
    expect(restored.items[0].note, isNull);
    expect(restored.generalNote, 'Bol su için');
    expect(restored.status, PlanStatus.active);
  });

  test('AC-10.2 aynı takviye aynı zamanla iki kez eklenemez; farklı zamanla '
      'eklenebilir', () {
    final items = [whey, creatine];

    expect(
      SupplementUtils.hasDuplicateItem(
        items,
        item('s1', SupplementTiming.postWorkout),
      ),
      isTrue,
    );
    expect(
      SupplementUtils.hasDuplicateItem(
        items,
        item('s1', SupplementTiming.morning),
      ),
      isFalse,
    );
    expect(
      SupplementUtils.hasDuplicateItem(
        items,
        item('s9', SupplementTiming.postWorkout),
      ),
      isFalse,
    );
    // Düzenlenen kalem kendisiyle karşılaştırılmaz.
    expect(
      SupplementUtils.hasDuplicateItem(items, whey, exceptIndex: 0),
      isFalse,
    );
    expect(
      SupplementUtils.hasDuplicateItem(items, whey, exceptIndex: 1),
      isTrue,
    );
  });

  test('AC-10.2 bir plan 1 ile 10 arasında kalem içerir', () {
    expect(
      SupplementUtils.itemsError(const []),
      'Plana en az bir takviye ekleyin.',
    );
    expect(SupplementUtils.itemsError([whey]), isNull);
    final ten = [
      for (var i = 0; i < 10; i++) item('s$i', SupplementTiming.morning),
    ];
    expect(SupplementUtils.itemsError(ten), isNull);
    expect(
      SupplementUtils.itemsError([
        ...ten,
        item('s10', SupplementTiming.morning),
      ]),
      'Bir plan en fazla 10 takviye içerebilir.',
    );
    expect(
      SupplementUtils.itemsError([whey, creatine, whey]),
      'Bu takviye aynı kullanım zamanıyla zaten planda var.',
    );
  });

  test('AC-10.3 kalemler kullanım zamanına göre belirtilen sırayla gruplanır; '
      'boş grup üretilmez', () {
    final evening = item('s4', SupplementTiming.evening, name: 'Magnezyum');
    final morning2 = item('s5', SupplementTiming.morning, name: 'D Vitamini');

    final groups = SupplementUtils.groupByTiming([
      evening,
      whey,
      creatine,
      morning2,
    ]);

    expect(groups.map((g) => g.timing).toList(), [
      SupplementTiming.morning,
      SupplementTiming.postWorkout,
      SupplementTiming.evening,
    ]);
    // Grup içinde plandaki sıra korunur.
    expect(groups.first.items.map((i) => i.supplementName).toList(), [
      'Kreatin',
      'D Vitamini',
    ]);
    expect(groups.last.items.single.supplementName, 'Magnezyum');
    expect(SupplementUtils.groupByTiming(const []), isEmpty);
    expect(SupplementTiming.values.map((t) => t.label).toList(), [
      'Sabah',
      'Antrenman öncesi',
      'Antrenman sonrası',
      'Yemekle',
      'Akşam',
    ]);
  });

  test('AC-10.2 plan formu doğrulayıcıları', () {
    expect(
      SupplementValidators.planTitle('Ab'),
      'Başlık 3 ile 60 karakter arasında olmalıdır.',
    );
    expect(SupplementValidators.planTitle('Kas Planı'), isNull);
    expect(SupplementValidators.itemDosage(' '), 'Dozu girin.');
    expect(SupplementValidators.itemDosage('a' * 51), 'Dozu girin.');
    expect(SupplementValidators.itemDosage('Günde 5 g'), isNull);
    expect(
      SupplementValidators.note('a' * 201),
      'En fazla 200 karakter girebilirsiniz.',
    );
    final start = DateTime(2027, 1, 4);
    expect(SupplementValidators.endDate(null, start), isNull);
    expect(
      SupplementValidators.endDate(start, start),
      'Bitiş, başlangıçtan sonra olmalıdır.',
    );
    expect(SupplementValidators.endDate(DateTime(2027, 2, 4), start), isNull);
  });

  group('repository', () {
    late FakeFirebaseFirestore firestore;
    late SupplementPlanRepository repository;
    final start = DateTime(2027, 1, 4);

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repository = SupplementPlanRepository(firestore);
      await seedTrainerGym(firestore);
      await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    });

    Future<String> create({
      String title = 'Kas Kazanım Planı',
      List<SupplementPlanItem>? items,
      String memberId = 'u1',
    }) => repository.createPlan(
      actor: trainer,
      memberId: memberId,
      memberName: 'Ali Kaya',
      title: title,
      items: items ?? [whey, creatine],
      startDate: start,
      generalNote: ' Bol su için ',
    );
    Future<Map<String, dynamic>> plan(String id) async =>
        (await firestore.collection('supplement_plans').doc(id).get()).data()!;
    Matcher validation(String message) => throwsA(
      isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
    );

    test('AC-10.4 plan oluşturma eski etkin planı archived, yenisini active '
        'yapar ve üyeye bildirim ekler', () async {
      final first = await create(title: 'İlk Plan');
      final second = await create(title: 'İkinci Plan', items: [omega]);

      expect((await plan(first))['status'], 'archived');
      final data = await plan(second);
      expect(data['status'], 'active');
      expect(data['gymId'], 'g1');
      expect(data['trainerId'], 't1');
      expect(data['trainerName'], 'Deniz Antrenör');
      expect(data['memberId'], 'u1');
      expect(data['title'], 'İkinci Plan');
      expect(data['generalNote'], 'Bol su için');
      expect(data['startDate'], Timestamp.fromDate(start));
      expect(data['items'], [
        {
          'supplementId': 's3',
          'supplementName': 'Omega 3',
          'dosage': 'Günde 1 ölçek',
          'timing': 'with_meal',
        },
      ]);
      final notifications = (await firestore.collection('notifications').get())
          .docs
          .map((doc) => doc.data())
          .toList();
      expect(notifications, hasLength(2));
      final last = notifications.firstWhere((n) => n['relatedId'] == second);
      expect(last['userId'], 'u1');
      expect(last['type'], 'supplement_plan_assigned');
      expect(last['title'], 'Yeni takviye planınız hazır');
      expect(
        last['body'],
        'Deniz Antrenör sizin için bir takviye planı hazırladı.',
      );
      // Üyenin tek etkin planı vardır.
      expect((await repository.watchActivePlan('u1').first)!.id, second);
    });

    test('AC-10.4 kalemsiz, yinelenen kalemli ya da öğrencisi olmayan üye için '
        'plan oluşturulamaz', () async {
      await expectLater(
        create(items: const []),
        validation('Plana en az bir takviye ekleyin.'),
      );
      await expectLater(
        create(items: [whey, whey]),
        validation('Bu takviye aynı kullanım zamanıyla zaten planda var.'),
      );
      await expectLater(
        create(memberId: 'u9'),
        validation('Bu üye artık öğrenciniz değil.'),
      );
      await firestore.collection('trainer_clients').doc('t1_u1').update({
        'status': 'ended',
      });
      await expectLater(create(), validation('Bu üye artık öğrenciniz değil.'));

      expect(
        (await firestore.collection('supplement_plans').get()).docs,
        isEmpty,
      );
      expect((await firestore.collection('notifications').get()).docs, isEmpty);
    });

    test('AC-10.4 etkin plan ve kalemleri birlikte güncellenir; arşivlenmiş '
        'plan değiştirilemez', () async {
      final id = await create();

      await repository.updatePlan(
        planId: id,
        title: ' Güncel Plan ',
        items: [
          item(
            's1',
            SupplementTiming.postWorkout,
            name: 'Whey Protein',
            dosage: 'Günde 2 ölçek',
          ),
        ],
        startDate: start,
        endDate: DateTime(2027, 3, 1),
        generalNote: '',
      );

      var data = await plan(id);
      expect(data['title'], 'Güncel Plan');
      expect(data['items'], hasLength(1));
      expect((data['items'] as List).single['dosage'], 'Günde 2 ölçek');
      expect(data['endDate'], Timestamp.fromDate(DateTime(2027, 3, 1)));
      expect(data.containsKey('generalNote'), isFalse);
      expect(data['status'], 'active');
      expect(data['memberId'], 'u1');

      await expectLater(
        repository.updatePlan(
          planId: id,
          title: 'Boş',
          items: const [],
          startDate: start,
        ),
        validation('Plana en az bir takviye ekleyin.'),
      );

      await repository.archive(id);
      data = await plan(id);
      expect(data['status'], 'archived');
      const message = 'Arşivlenmiş plan değiştirilemez.';
      await expectLater(
        repository.updatePlan(
          planId: id,
          title: 'Yeni',
          items: [whey],
          startDate: start,
        ),
        validation(message),
      );
      await expectLater(repository.archive(id), validation(message));
      expect(await repository.watchActivePlan('u1').first, isNull);
    });

    test(
      'AC-10.4 antrenör öğrencinin planlarını etkin olan üstte görür',
      () async {
        final old = await create(title: 'Eski Plan');
        final current = await create(title: 'Güncel Plan');

        final plans = await repository.watchMemberPlans('u1').first;

        expect(plans.map((p) => p.id).toList(), [current, old]);
        expect(plans.map((p) => p.status).toList(), [
          PlanStatus.active,
          PlanStatus.archived,
        ]);
        expect(
          (await repository.watchPlan(current).first)!.items,
          hasLength(2),
        );
        expect(await repository.watchPlan('yok').first, isNull);
      },
    );
  });
}
