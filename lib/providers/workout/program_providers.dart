// P-9.3, P-9.4 – Antrenman programı: listeleme, düzenleme ve üyenin programı
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/enums.dart';
import '../../models/exercise.dart';
import '../../models/program_exercise.dart';
import '../../models/workout_program.dart';
import '../../repositories/workout_program_repository.dart';
import '../user/actor_mixin.dart';
import '../user/user_providers.dart';

/// Antrenörün gördüğü: öğrencinin programları (etkin, taslak, arşivlenmiş).
final memberProgramsProvider = StreamProvider.autoDispose
    .family<List<WorkoutProgram>, String>(
      (ref, memberId) => ref
          .watch(workoutProgramRepositoryProvider)
          .watchMemberPrograms(memberId),
    );

/// Tek bir program; canlı dinlenir.
final programProvider = StreamProvider.autoDispose
    .family<WorkoutProgram?, String>(
      (ref, programId) =>
          ref.watch(workoutProgramRepositoryProvider).watchProgram(programId),
    );

// P-9.4
/// Oturumdaki üyenin etkin programı; yoksa null. Canlı dinlenir: antrenör
/// programı yayınladığında ya da arşivlediğinde ekran kendiliğinden değişir.
final myActiveProgramProvider = StreamProvider.autoDispose<WorkoutProgram?>((
  ref,
) {
  final (isKnown, userId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.id)),
  );
  if (!isKnown) return Stream<WorkoutProgram?>.multi((_) {});
  if (userId == null) return Stream.value(null);
  return ref.watch(workoutProgramRepositoryProvider).watchActiveProgram(userId);
});

/// Bir programın satırlarını isteyen anahtar.
typedef ProgramRowsRequest = ({String programId, String memberId});

/// Programın satırları: güne ve gün içindeki sıraya göre; canlı dinlenir.
final programRowsProvider = StreamProvider.autoDispose
    .family<List<ProgramExercise>, ProgramRowsRequest>(
      (ref, request) => ref
          .watch(workoutProgramRepositoryProvider)
          .watchRows(programId: request.programId, memberId: request.memberId),
    );

final programEditorControllerProvider =
    AsyncNotifierProvider<ProgramEditorController, void>(
      ProgramEditorController.new,
    );

class ProgramEditorController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  WorkoutProgramRepository get _repository =>
      ref.read(workoutProgramRepositoryProvider);

  /// Taslak program oluşturur; başarılıysa programın kimliğini döndürür.
  Future<String?> create({
    required String memberId,
    required String memberName,
    required String title,
    required ProgramGoal goal,
    required int daysPerWeek,
    required DateTime startDate,
    DateTime? endDate,
    String? description,
  }) async {
    String? id;
    final ok = await runAsActor((actor) async {
      id = await _repository.createProgram(
        actor: actor,
        memberId: memberId,
        memberName: memberName,
        title: title,
        goal: goal,
        daysPerWeek: daysPerWeek,
        startDate: startDate,
        endDate: endDate,
        description: description,
      );
    });
    return ok ? id : null;
  }

  Future<bool> updateHeader({
    required String programId,
    required String title,
    required ProgramGoal goal,
    required int daysPerWeek,
    required DateTime startDate,
    DateTime? endDate,
    String? description,
  }) {
    return runAsActor(
      (_) => _repository.updateHeader(
        programId: programId,
        title: title,
        goal: goal,
        daysPerWeek: daysPerWeek,
        startDate: startDate,
        endDate: endDate,
        description: description,
      ),
    );
  }

  Future<bool> addRow({
    required String programId,
    required int dayNumber,
    required String dayTitle,
    required Exercise exercise,
    required int sets,
    required String reps,
    required int restSeconds,
    double? weightKg,
    String? note,
  }) {
    return runAsActor(
      (_) => _repository.addRow(
        programId: programId,
        dayNumber: dayNumber,
        dayTitle: dayTitle,
        exercise: exercise,
        sets: sets,
        reps: reps,
        restSeconds: restSeconds,
        weightKg: weightKg,
        note: note,
      ),
    );
  }

  Future<bool> updateRow({
    required ProgramExercise row,
    required int sets,
    required String reps,
    required int restSeconds,
    double? weightKg,
    String? note,
  }) {
    return runAsActor(
      (_) => _repository.updateRow(
        row: row,
        sets: sets,
        reps: reps,
        restSeconds: restSeconds,
        weightKg: weightKg,
        note: note,
      ),
    );
  }

  Future<bool> deleteRow(ProgramExercise row) =>
      runAsActor((_) => _repository.deleteRow(row));

  Future<bool> renameDay({
    required String programId,
    required int dayNumber,
    required String dayTitle,
  }) {
    return runAsActor(
      (_) => _repository.renameDay(
        programId: programId,
        dayNumber: dayNumber,
        dayTitle: dayTitle,
      ),
    );
  }

  /// İki satırın sırasını yer değiştirir (yukarı ya da aşağı taşıma).
  Future<bool> swapRows(ProgramExercise first, ProgramExercise second) =>
      runAsActor((_) => _repository.swapRows(first, second));

  Future<bool> publish(String programId) {
    return runAsActor(
      (actor) => _repository.publish(actor: actor, programId: programId),
    );
  }

  Future<bool> archive(String programId) =>
      runAsActor((_) => _repository.archive(programId));
}
