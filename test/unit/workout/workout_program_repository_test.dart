// P-9.2 – Program repository'si testleri (AC-9.4, AC-9.5)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/exercise.dart';
import 'package:yenifit/models/program_exercise.dart';
import 'package:yenifit/repositories/workout_program_repository.dart';

import '../appointment/appointment_test_data.dart';

const Exercise squat = Exercise(
  id: 'e1',
  gymId: 'global',
  name: 'Squat',
  nameLower: 'squat',
  muscleGroup: MuscleGroup.legs,
  equipment: Equipment.barbell,
  difficulty: Difficulty.intermediate,
  isActive: true,
  createdBy: 'admin',
);
const Exercise bench = Exercise(
  id: 'e2',
  gymId: 'global',
  name: 'Bench Press',
  nameLower: 'bench press',
  muscleGroup: MuscleGroup.chest,
  equipment: Equipment.barbell,
  difficulty: Difficulty.intermediate,
  isActive: true,
  createdBy: 'admin',
);

void main() {
  late FakeFirebaseFirestore firestore;
  late WorkoutProgramRepository repository;
  final start = DateTime(2027, 1, 4);

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = WorkoutProgramRepository(firestore);
    await seedTrainerGym(firestore);
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
  });

  Future<String> create({int daysPerWeek = 2, String title = 'Başlangıç'}) =>
      repository.createProgram(
        actor: trainer,
        memberId: 'u1',
        memberName: 'Ali Kaya',
        title: title,
        goal: ProgramGoal.muscleGain,
        daysPerWeek: daysPerWeek,
        startDate: start,
      );
  Future<void> add(
    String programId,
    int day,
    Exercise exercise, {
    String title = 'Gün',
  }) => repository.addRow(
    programId: programId,
    dayNumber: day,
    dayTitle: title,
    exercise: exercise,
    sets: 3,
    reps: '8-12',
    restSeconds: 90,
  );
  Future<List<ProgramExercise>> rows(String programId) =>
      repository.watchRows(programId: programId, memberId: 'u1').first;
  Future<Map<String, dynamic>> programData(String id) async =>
      (await firestore.collection('workout_programs').doc(id).get()).data()!;
  Matcher validation(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );

  test('AC-9.5 program taslak olarak oluşur; yalnızca etkin öğrenci için '
      'oluşturulabilir', () async {
    final id = await create();

    final data = await programData(id);
    expect(data['status'], 'draft');
    expect(data['gymId'], 'g1');
    expect(data['trainerId'], 't1');
    expect(data['trainerName'], 'Deniz Antrenör');
    expect(data['memberId'], 'u1');
    expect(data['memberName'], 'Ali Kaya');
    expect(data['title'], 'Başlangıç');
    expect(data['goal'], 'muscle_gain');
    expect(data['daysPerWeek'], 2);
    expect(data['startDate'], Timestamp.fromDate(start));

    // İlişkisi olmayan ya da sonlanmış üye için program oluşturulamaz.
    await expectLater(
      repository.createProgram(
        actor: trainer,
        memberId: 'u9',
        memberName: 'Yabancı',
        title: 'Program',
        goal: ProgramGoal.strength,
        daysPerWeek: 3,
        startDate: start,
      ),
      validation('Bu üye artık öğrenciniz değil.'),
    );
    await firestore.collection('trainer_clients').doc('t1_u1').update({
      'status': 'ended',
    });
    await expectLater(create(), validation('Bu üye artık öğrenciniz değil.'));
    expect(
      (await firestore.collection('workout_programs').get()).docs,
      hasLength(1),
    );
  });

  test('AC-9.4 satırlar günün sonuna eklenir; salon, antrenör ve üye '
      'programdan, ad ve kas grubu katalogdan kopyalanır', () async {
    final id = await create();
    await add(id, 1, squat, title: 'Bacak');
    await add(id, 1, bench, title: 'Bacak');
    await add(id, 2, bench, title: 'Göğüs');

    final list = await rows(id);

    expect(
      [
        for (final r in list)
          '${r.dayNumber}/${r.orderIndex} ${r.exerciseName}',
      ],
      ['1/0 Squat', '1/1 Bench Press', '2/0 Bench Press'],
    );
    final first = list.first;
    expect(first.programId, id);
    expect(first.gymId, 'g1');
    expect(first.trainerId, 't1');
    expect(first.memberId, 'u1');
    expect(first.exerciseId, 'e1');
    expect(first.muscleGroup, MuscleGroup.legs);
    expect(first.dayTitle, 'Bacak');
    expect(first.sets, 3);
    expect(first.reps, '8-12');
    expect(first.restSeconds, 90);
    expect(first.weightKg, isNull);
  });

  test(
    'AC-9.4 satır taşıma iki satırın orderIndex değerini yer değiştirir',
    () async {
      final id = await create();
      await add(id, 1, squat);
      await add(id, 1, bench);
      var list = await rows(id);
      expect(list.map((r) => r.exerciseName).toList(), [
        'Squat',
        'Bench Press',
      ]);

      await repository.swapRows(list[0], list[1]);

      list = await rows(id);
      expect(list.map((r) => r.exerciseName).toList(), [
        'Bench Press',
        'Squat',
      ]);
      expect(list.map((r) => r.orderIndex).toList(), [0, 1]);
    },
  );

  test('AC-9.4 satır düzenlenir ve silinir; gün başlığı o günün bütün '
      'satırlarında değişir', () async {
    final id = await create();
    await add(id, 1, squat, title: 'Bacak');
    await add(id, 1, bench, title: 'Bacak');
    await add(id, 2, bench, title: 'Göğüs');
    var list = await rows(id);

    await repository.updateRow(
      row: list.first,
      sets: 5,
      reps: '5',
      restSeconds: 180,
      weightKg: 82.5,
      note: ' Dizler dışarı ',
    );
    await repository.renameDay(
      programId: id,
      dayNumber: 1,
      dayTitle: ' Alt Vücut ',
    );
    await repository.deleteRow(list[1]);

    list = await rows(id);
    expect(list, hasLength(2));
    final updated = list.first;
    expect(updated.sets, 5);
    expect(updated.reps, '5');
    expect(updated.restSeconds, 180);
    expect(updated.weightKg, 82.5);
    expect(updated.note, 'Dizler dışarı');
    expect(updated.dayTitle, 'Alt Vücut');
    expect(updated.exerciseName, 'Squat');
    expect(list.last.dayTitle, 'Göğüs');
  });

  test('AC-9.5 yayınlama eski etkin programı archived, yenisini active yapar '
      've üyeye bildirim ekler', () async {
    final first = await create(title: 'İlk Program');
    await add(first, 1, squat);
    await add(first, 2, bench);
    await repository.publish(actor: trainer, programId: first);
    expect((await programData(first))['status'], 'active');

    final second = await create(title: 'İkinci Program');
    await add(second, 1, bench);
    await add(second, 2, squat);
    await repository.publish(actor: trainer, programId: second);

    expect((await programData(first))['status'], 'archived');
    expect((await programData(second))['status'], 'active');
    final notifications = (await firestore.collection('notifications').get())
        .docs
        .map((doc) => doc.data())
        .toList();
    expect(notifications, hasLength(2));
    final last = notifications.firstWhere((n) => n['relatedId'] == second);
    expect(last['userId'], 'u1');
    expect(last['type'], 'program_assigned');
    expect(last['title'], 'Yeni antrenman programınız hazır');
    expect(
      last['body'],
      'Deniz Antrenör sizin için "İkinci Program" programını hazırladı.',
    );
    // Üyenin tek etkin programı vardır.
    expect((await repository.watchActiveProgram('u1').first)!.id, second);
  });

  test('AC-9.5 bir günü boş program yayınlanamaz; durum draft kalır', () async {
    final id = await create();
    await add(id, 1, squat);

    await expectLater(
      repository.publish(actor: trainer, programId: id),
      validation('Yayınlamadan önce her güne en az bir egzersiz ekleyin.'),
    );

    expect((await programData(id))['status'], 'draft');
    expect((await firestore.collection('notifications').get()).docs, isEmpty);
    // Taslak program üyenin sorgusuna girmez.
    expect(await repository.watchActiveProgram('u1').first, isNull);
  });

  test(
    'AC-9.5 arşivlenmiş program değiştirilemez ve yeniden yayınlanamaz',
    () async {
      final id = await create();
      await add(id, 1, squat);
      await add(id, 2, bench);
      final list = await rows(id);
      await repository.archive(id);
      expect((await programData(id))['status'], 'archived');
      const message = 'Arşivlenmiş program değiştirilemez.';

      await expectLater(add(id, 1, bench), validation(message));
      await expectLater(repository.deleteRow(list.first), validation(message));
      await expectLater(
        repository.swapRows(list[0], list[1]),
        validation(message),
      );
      await expectLater(
        repository.publish(actor: trainer, programId: id),
        validation(message),
      );
      await expectLater(repository.archive(id), validation(message));
      await expectLater(
        repository.updateHeader(
          programId: id,
          title: 'Yeni',
          goal: ProgramGoal.strength,
          daysPerWeek: 2,
          startDate: start,
        ),
        validation(message),
      );
      expect(await rows(id), hasLength(2));
    },
  );

  test('AC-9.5 başlık düzenlenir; haftalık gün sayısı azaltılınca kaldırılan '
      'günlerin satırları silinir', () async {
    final id = await create(daysPerWeek: 3);
    await add(id, 1, squat);
    await add(id, 2, bench);
    await add(id, 3, squat);
    await add(id, 3, bench);

    await repository.updateHeader(
      programId: id,
      title: ' Güç Programı ',
      goal: ProgramGoal.strength,
      daysPerWeek: 2,
      startDate: start,
      endDate: DateTime(2027, 3, 1),
      description: ' 8 haftalık ',
    );

    final data = await programData(id);
    expect(data['title'], 'Güç Programı');
    expect(data['goal'], 'strength');
    expect(data['daysPerWeek'], 2);
    expect(data['endDate'], Timestamp.fromDate(DateTime(2027, 3, 1)));
    expect(data['description'], '8 haftalık');
    expect(data['status'], 'draft');
    expect(data['memberId'], 'u1');
    final list = await rows(id);
    expect(list.map((r) => r.dayNumber).toList(), [1, 2]);
  });

  test('AC-9.5 antrenör öğrencinin programlarını etkin, taslak, arşivlenmiş '
      'sırasıyla görür; üye yalnızca etkin programını görür', () async {
    final archived = await create(title: 'Eski');
    await repository.archive(archived);
    final active = await create(title: 'Güncel');
    await add(active, 1, squat);
    await add(active, 2, bench);
    await repository.publish(actor: trainer, programId: active);
    final draft = await create(title: 'Hazırlanıyor');

    final forTrainer = await repository.watchMemberPrograms('u1').first;
    final forMember = await repository.watchActiveProgram('u1').first;

    expect(forTrainer.map((p) => p.id).toList(), [active, draft, archived]);
    expect(forMember!.id, active);
    expect((await repository.watchProgram(draft).first)!.title, 'Hazırlanıyor');
    expect(await repository.watchProgram('yok').first, isNull);
  });
}
