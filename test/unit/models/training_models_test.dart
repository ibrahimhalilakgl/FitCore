// P-2.5 – Model testleri: `exercises`, `workout_programs`, `program_exercises`, `workout_logs`, `supplements`, `supplement_plans`, `body_measurements`, `notifications`, `announcements` (AC-2.1 – AC-2.3)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/announcement.dart';
import 'package:yenifit/models/app_notification.dart';
import 'package:yenifit/models/body_measurement.dart';
import 'package:yenifit/models/exercise.dart';
import 'package:yenifit/models/program_exercise.dart';
import 'package:yenifit/models/supplement.dart';
import 'package:yenifit/models/supplement_plan.dart';
import 'package:yenifit/models/workout_log.dart';
import 'package:yenifit/models/workout_program.dart';

import 'documented_fields.dart';

void main() {
  group('exercises', () {
    final full = Exercise(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      name: 'name-değeri',
      nameLower: 'nameLower-değeri',
      muscleGroup: MuscleGroup.values.first,
      equipment: Equipment.values.first,
      difficulty: Difficulty.values.first,
      description: 'description-değeri',
      videoUrl: 'videoUrl-değeri',
      isActive: true,
      createdBy: 'createdBy-değeri',
    );

    test('AC-2.1 exercises modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('exercises'));
    });

    test('AC-2.2 exercises: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = Exercise.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 exercises: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = Exercise(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        name: 'name-değeri',
        nameLower: 'nameLower-değeri',
        muscleGroup: MuscleGroup.values.first,
        equipment: Equipment.values.first,
        difficulty: Difficulty.values.first,
        isActive: true,
        createdBy: 'createdBy-değeri',
      );
      final map = minimal.toMap();
      for (final field in ['description', 'videoUrl']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => Exercise.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => Exercise.fromMap('kayit-3', {
          for (final field in documentedFields('exercises')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('workout_programs', () {
    final full = WorkoutProgram(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      trainerId: 'trainerId-değeri',
      trainerName: 'trainerName-değeri',
      memberId: 'memberId-değeri',
      memberName: 'memberName-değeri',
      title: 'title-değeri',
      goal: ProgramGoal.values.first,
      description: 'description-değeri',
      daysPerWeek: 3,
      startDate: DateTime(2026, 12, 9, 14, 30),
      endDate: DateTime(2026, 12, 9, 14, 30),
      status: ProgramStatus.values.first,
    );

    test('AC-2.1 workout_programs modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('workout_programs'));
    });

    test('AC-2.2 workout_programs: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = WorkoutProgram.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 workout_programs: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = WorkoutProgram(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        trainerId: 'trainerId-değeri',
        trainerName: 'trainerName-değeri',
        memberId: 'memberId-değeri',
        memberName: 'memberName-değeri',
        title: 'title-değeri',
        goal: ProgramGoal.values.first,
        daysPerWeek: 3,
        startDate: DateTime(2026, 12, 9, 14, 30),
        status: ProgramStatus.values.first,
      );
      final map = minimal.toMap();
      for (final field in ['description', 'endDate']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(
        () => WorkoutProgram.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => WorkoutProgram.fromMap('kayit-3', {
          for (final field in documentedFields('workout_programs')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('program_exercises', () {
    final full = ProgramExercise(
      id: 'kayit-1',
      programId: 'programId-değeri',
      gymId: 'gymId-değeri',
      trainerId: 'trainerId-değeri',
      memberId: 'memberId-değeri',
      dayNumber: 3,
      dayTitle: 'dayTitle-değeri',
      orderIndex: 3,
      exerciseId: 'exerciseId-değeri',
      exerciseName: 'exerciseName-değeri',
      muscleGroup: MuscleGroup.values.first,
      sets: 3,
      reps: 'reps-değeri',
      restSeconds: 3,
      weightKg: 72.5,
      note: 'note-değeri',
    );

    test('AC-2.1 program_exercises modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('program_exercises'));
    });

    test('AC-2.2 program_exercises: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = ProgramExercise.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 program_exercises: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = ProgramExercise(
        id: 'kayit-1',
        programId: 'programId-değeri',
        gymId: 'gymId-değeri',
        trainerId: 'trainerId-değeri',
        memberId: 'memberId-değeri',
        dayNumber: 3,
        dayTitle: 'dayTitle-değeri',
        orderIndex: 3,
        exerciseId: 'exerciseId-değeri',
        exerciseName: 'exerciseName-değeri',
        muscleGroup: MuscleGroup.values.first,
        sets: 3,
        reps: 'reps-değeri',
        restSeconds: 3,
      );
      final map = minimal.toMap();
      for (final field in ['weightKg', 'note']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(
        () => ProgramExercise.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => ProgramExercise.fromMap('kayit-3', {
          for (final field in documentedFields('program_exercises')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('workout_logs', () {
    final full = WorkoutLog(
      id: 'kayit-1',
      memberId: 'memberId-değeri',
      programId: 'programId-değeri',
      programTitle: 'programTitle-değeri',
      dayNumber: 3,
      dayTitle: 'dayTitle-değeri',
      performedAt: DateTime(2026, 12, 9, 14, 30),
      durationMinutes: 3,
      completedExerciseCount: 3,
      totalExerciseCount: 3,
      difficultyRating: 3,
      note: 'note-değeri',
    );

    test('AC-2.1 workout_logs modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('workout_logs'));
    });

    test('AC-2.2 workout_logs: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = WorkoutLog.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 workout_logs: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = WorkoutLog(
        id: 'kayit-1',
        memberId: 'memberId-değeri',
        programId: 'programId-değeri',
        programTitle: 'programTitle-değeri',
        dayNumber: 3,
        dayTitle: 'dayTitle-değeri',
        performedAt: DateTime(2026, 12, 9, 14, 30),
        durationMinutes: 3,
        completedExerciseCount: 3,
        totalExerciseCount: 3,
      );
      final map = minimal.toMap();
      for (final field in ['difficultyRating', 'note']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => WorkoutLog.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => WorkoutLog.fromMap('kayit-3', {
          for (final field in documentedFields('workout_logs')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('supplements', () {
    final full = Supplement(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      name: 'name-değeri',
      nameLower: 'nameLower-değeri',
      category: SupplementCategory.values.first,
      description: 'description-değeri',
      defaultDosage: 'defaultDosage-değeri',
      warnings: 'warnings-değeri',
      isActive: true,
      createdBy: 'createdBy-değeri',
    );

    test('AC-2.1 supplements modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('supplements'));
    });

    test('AC-2.2 supplements: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = Supplement.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 supplements: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = Supplement(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        name: 'name-değeri',
        nameLower: 'nameLower-değeri',
        category: SupplementCategory.values.first,
        defaultDosage: 'defaultDosage-değeri',
        isActive: true,
        createdBy: 'createdBy-değeri',
      );
      final map = minimal.toMap();
      for (final field in ['description', 'warnings']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => Supplement.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => Supplement.fromMap('kayit-3', {
          for (final field in documentedFields('supplements')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('supplement_plans', () {
    final full = SupplementPlan(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      trainerId: 'trainerId-değeri',
      trainerName: 'trainerName-değeri',
      memberId: 'memberId-değeri',
      memberName: 'memberName-değeri',
      title: 'title-değeri',
      items: [
        const SupplementPlanItem(
          supplementId: 's1',
          supplementName: 'Kreatin',
          dosage: 'Günde 5 g',
          timing: SupplementTiming.postWorkout,
          note: 'Bol suyla',
        ),
        const SupplementPlanItem(
          supplementId: 's2',
          supplementName: 'Omega 3',
          dosage: '1 kapsül',
          timing: SupplementTiming.withMeal,
        ),
      ],
      generalNote: 'generalNote-değeri',
      startDate: DateTime(2026, 12, 9, 14, 30),
      endDate: DateTime(2026, 12, 9, 14, 30),
      status: PlanStatus.values.first,
    );

    test('AC-2.1 supplement_plans modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('supplement_plans'));
    });

    test('AC-2.2 supplement_plans: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = SupplementPlan.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 supplement_plans: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = SupplementPlan(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        trainerId: 'trainerId-değeri',
        trainerName: 'trainerName-değeri',
        memberId: 'memberId-değeri',
        memberName: 'memberName-değeri',
        title: 'title-değeri',
        items: [
          const SupplementPlanItem(
            supplementId: 's1',
            supplementName: 'Kreatin',
            dosage: 'Günde 5 g',
            timing: SupplementTiming.postWorkout,
            note: 'Bol suyla',
          ),
          const SupplementPlanItem(
            supplementId: 's2',
            supplementName: 'Omega 3',
            dosage: '1 kapsül',
            timing: SupplementTiming.withMeal,
          ),
        ],
        startDate: DateTime(2026, 12, 9, 14, 30),
        status: PlanStatus.values.first,
      );
      final map = minimal.toMap();
      for (final field in ['generalNote', 'endDate']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(
        () => SupplementPlan.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => SupplementPlan.fromMap('kayit-3', {
          for (final field in documentedFields('supplement_plans')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('body_measurements', () {
    final full = BodyMeasurement(
      id: 'kayit-1',
      memberId: 'memberId-değeri',
      measuredAt: DateTime(2026, 12, 9, 14, 30),
      weightKg: 72.5,
      bodyFatPercent: 72.5,
      muscleMassKg: 72.5,
      chestCm: 72.5,
      waistCm: 72.5,
      hipCm: 72.5,
      armCm: 72.5,
      thighCm: 72.5,
      note: 'note-değeri',
      recordedBy: 'recordedBy-değeri',
      recordedByRole: UserRole.values.first,
    );

    test('AC-2.1 body_measurements modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('body_measurements'));
    });

    test('AC-2.2 body_measurements: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = BodyMeasurement.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 body_measurements: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = BodyMeasurement(
        id: 'kayit-1',
        memberId: 'memberId-değeri',
        measuredAt: DateTime(2026, 12, 9, 14, 30),
        weightKg: 72.5,
        recordedBy: 'recordedBy-değeri',
        recordedByRole: UserRole.values.first,
      );
      final map = minimal.toMap();
      for (final field in [
        'bodyFatPercent',
        'muscleMassKg',
        'chestCm',
        'waistCm',
        'hipCm',
        'armCm',
        'thighCm',
        'note',
      ]) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(
        () => BodyMeasurement.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => BodyMeasurement.fromMap('kayit-3', {
          for (final field in documentedFields('body_measurements')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('notifications', () {
    final full = AppNotification(
      id: 'kayit-1',
      userId: 'userId-değeri',
      gymId: 'gymId-değeri',
      type: NotificationType.values.first,
      title: 'title-değeri',
      body: 'body-değeri',
      relatedType: 'relatedType-değeri',
      relatedId: 'relatedId-değeri',
      isRead: true,
      createdBy: 'createdBy-değeri',
    );

    test('AC-2.1 notifications modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('notifications'));
    });

    test('AC-2.2 notifications: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = AppNotification.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 notifications: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = AppNotification(
        id: 'kayit-1',
        userId: 'userId-değeri',
        type: NotificationType.values.first,
        title: 'title-değeri',
        body: 'body-değeri',
        isRead: true,
        createdBy: 'createdBy-değeri',
      );
      final map = minimal.toMap();
      for (final field in ['gymId', 'relatedType', 'relatedId']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(
        () => AppNotification.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => AppNotification.fromMap('kayit-3', {
          for (final field in documentedFields('notifications')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('announcements', () {
    final full = Announcement(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      title: 'title-değeri',
      body: 'body-değeri',
      audience: Audience.values.first,
      isPinned: true,
      publishedAt: DateTime(2026, 12, 9, 14, 30),
      createdBy: 'createdBy-değeri',
      createdByName: 'createdByName-değeri',
    );

    test('AC-2.1 announcements modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('announcements'));
    });

    test('AC-2.2 announcements: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = Announcement.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 announcements: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = Announcement(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        title: 'title-değeri',
        body: 'body-değeri',
        audience: Audience.values.first,
        isPinned: true,
        publishedAt: DateTime(2026, 12, 9, 14, 30),
        createdBy: 'createdBy-değeri',
        createdByName: 'createdByName-değeri',
      );
      final map = minimal.toMap();
      expect(map.keys.toSet(), documentedFields('announcements'));
      expect(map.values, everyElement(isNotNull));
      expect(() => Announcement.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => Announcement.fromMap('kayit-3', {
          for (final field in documentedFields('announcements')) field: 42,
        }),
        returnsNormally,
      );
    });
  });
}
