// P-9.2 – Program kuralları: yayınlama koşulu, bugünün günü, durum geçişleri
// (AC-9.1, AC-9.2)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/workout_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/program_exercise.dart';
import 'package:yenifit/models/workout_program.dart';

WorkoutProgram program({
  int daysPerWeek = 3,
  ProgramStatus status = ProgramStatus.draft,
  String id = 'p1',
  DateTime? start,
}) => WorkoutProgram(
  id: id,
  gymId: 'g1',
  trainerId: 't1',
  trainerName: 'Deniz Antrenör',
  memberId: 'u1',
  memberName: 'Ali Kaya',
  title: 'Başlangıç',
  goal: ProgramGoal.generalFitness,
  daysPerWeek: daysPerWeek,
  startDate: start ?? DateTime(2027, 1, 1),
  status: status,
);

ProgramExercise row(
  int day,
  int order, {
  String title = 'Gün',
  String id = '',
}) => ProgramExercise(
  id: id.isEmpty ? 'r${day}_$order' : id,
  programId: 'p1',
  gymId: 'g1',
  trainerId: 't1',
  memberId: 'u1',
  dayNumber: day,
  dayTitle: title,
  orderIndex: order,
  exerciseId: 'e1',
  exerciseName: 'Squat',
  muscleGroup: MuscleGroup.legs,
  sets: 3,
  reps: '12',
  restSeconds: 60,
);

void main() {
  test('AC-9.1 her günü dolu ve başlıklı program yayınlanabilir', () {
    final rows = [row(1, 0), row(1, 1), row(2, 0), row(3, 0)];

    expect(WorkoutUtils.canPublish(program(), rows), isTrue);
  });

  test('AC-9.1 boş günü olan program yayınlanamaz', () {
    // 3 günlük programda 3. günün satırı yok.
    expect(WorkoutUtils.canPublish(program(), [row(1, 0), row(2, 0)]), isFalse);
    expect(WorkoutUtils.canPublish(program(), const []), isFalse);
    // Fazladan bir günün (4.) satırı eksik günü kapatmaz.
    expect(
      WorkoutUtils.canPublish(program(), [row(1, 0), row(2, 0), row(4, 0)]),
      isFalse,
    );
  });

  test('AC-9.1 başlıksız günü olan program yayınlanamaz', () {
    final rows = [row(1, 0), row(2, 0, title: '  '), row(3, 0)];

    expect(WorkoutUtils.canPublish(program(), rows), isFalse);
  });

  test('AC-9.2 bugünün günü: kayıt yokken 1; son günden sonra yeniden 1', () {
    expect(WorkoutUtils.todaysDayNumber(3, null), 1);
    expect(WorkoutUtils.todaysDayNumber(3, 1), 2);
    expect(WorkoutUtils.todaysDayNumber(3, 2), 3);
    expect(WorkoutUtils.todaysDayNumber(3, 3), 1);
    // Gün sayısı sonradan azaltılmışsa da baştan başlar.
    expect(WorkoutUtils.todaysDayNumber(3, 5), 1);
    expect(WorkoutUtils.todaysDayNumber(1, 1), 1);
  });

  test('AC-9.1 durum geçişleri: taslak yayınlanır ya da arşivlenir; '
      'arşivlenmiş program değişmez', () {
    expect(WorkoutUtils.allowedTransitions(ProgramStatus.draft), {
      ProgramStatus.active,
      ProgramStatus.archived,
    });
    expect(WorkoutUtils.allowedTransitions(ProgramStatus.active), {
      ProgramStatus.archived,
    });
    expect(WorkoutUtils.allowedTransitions(ProgramStatus.archived), isEmpty);
  });

  test('AC-9.1 günün satırları sırasına göre gelir; günün başlığı '
      'satırlardan okunur', () {
    final rows = [
      row(1, 2, id: 'c', title: 'Bacak'),
      row(2, 0, id: 'x', title: 'Sırt'),
      row(1, 0, id: 'a', title: 'Bacak'),
      row(1, 1, id: 'b', title: 'Bacak'),
    ];

    expect(WorkoutUtils.rowsOfDay(rows, 1).map((r) => r.id).toList(), [
      'a',
      'b',
      'c',
    ]);
    expect(WorkoutUtils.dayTitleOf(rows, 1), 'Bacak');
    expect(WorkoutUtils.dayTitleOf(rows, 2), 'Sırt');
    expect(WorkoutUtils.dayTitleOf(rows, 3), isNull);
  });

  test('AC-9.1 programlar etkin, taslak, arşivlenmiş sırasıyla; aynı durumda '
      'yeniden eskiye dizilir', () {
    final sorted = WorkoutUtils.sortPrograms([
      program(
        id: 'arsiv',
        status: ProgramStatus.archived,
        start: DateTime(2026, 10, 1),
      ),
      program(id: 'taslakEski', start: DateTime(2026, 12, 1)),
      program(
        id: 'etkin',
        status: ProgramStatus.active,
        start: DateTime(2026, 11, 1),
      ),
      program(id: 'taslakYeni', start: DateTime(2027, 1, 5)),
    ]);

    expect(sorted.map((p) => p.id).toList(), [
      'etkin',
      'taslakYeni',
      'taslakEski',
      'arsiv',
    ]);
  });

  test('AC-9.1 program formu doğrulayıcıları', () {
    expect(
      WorkoutValidators.programTitle('Ab'),
      'Başlık 3 ile 60 karakter arasında olmalıdır.',
    );
    expect(WorkoutValidators.programTitle('Başlangıç'), isNull);
    expect(
      WorkoutValidators.dayTitle('A'),
      'Gün başlığı 2 ile 40 karakter arasında olmalıdır.',
    );
    expect(WorkoutValidators.dayTitle('Göğüs ve Arka Kol'), isNull);
    expect(
      WorkoutValidators.daysPerWeek('0'),
      'Değer 1 ile 7 arasında olmalıdır.',
    );
    expect(
      WorkoutValidators.daysPerWeek('8'),
      'Değer 1 ile 7 arasında olmalıdır.',
    );
    expect(WorkoutValidators.daysPerWeek('7'), isNull);
    expect(WorkoutValidators.sets('11'), 'Değer 1 ile 10 arasında olmalıdır.');
    expect(WorkoutValidators.sets('2,5'), 'Değer 1 ile 10 arasında olmalıdır.');
    expect(WorkoutValidators.sets('4'), isNull);
    expect(WorkoutValidators.reps(''), 'Tekrar sayısını girin.');
    expect(WorkoutValidators.reps('8-12 tekrar'), 'Tekrar sayısını girin.');
    expect(WorkoutValidators.reps('8-12'), isNull);
    expect(
      WorkoutValidators.restSeconds('601'),
      'Değer 0 ile 600 arasında olmalıdır.',
    );
    expect(WorkoutValidators.restSeconds('0'), isNull);
    expect(WorkoutValidators.weightKg(''), isNull);
    expect(
      WorkoutValidators.weightKg('501'),
      'Değer 0 ile 500 arasında olmalıdır.',
    );
    expect(WorkoutValidators.weightKg('42,5'), isNull);
    final start = DateTime(2027, 1, 10);
    expect(WorkoutValidators.endDate(null, start), isNull);
    expect(
      WorkoutValidators.endDate(DateTime(2027, 1, 10), start),
      'Bitiş, başlangıçtan sonra olmalıdır.',
    );
    expect(WorkoutValidators.endDate(DateTime(2027, 2, 10), start), isNull);
  });
}
