// P-9.2 – `workout_programs` ve `program_exercises` koleksiyonlarının veri
// erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/workout_utils.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/exercise.dart';
import '../models/program_exercise.dart';
import '../models/workout_program.dart';
import '../services/firebase_providers.dart';
import 'notification_repository.dart';

final workoutProgramRepositoryProvider = Provider<WorkoutProgramRepository>(
  (ref) => WorkoutProgramRepository(
    ref.watch(firestoreProvider),
    notifications: ref.watch(notificationRepositoryProvider),
  ),
);

class WorkoutProgramRepository {
  WorkoutProgramRepository(
    this._firestore, {
    NotificationRepository? notifications,
  }) : _notifications = notifications ?? NotificationRepository(_firestore);

  static const String notClientMessage = 'Bu üye artık öğrenciniz değil.';
  static const String archivedMessage = 'Arşivlenmiş program değiştirilemez.';
  static const String statusChangedMessage = 'Bu programın durumu değişti.';

  /// Bir toplu yazmaya konan en fazla işlem sayısı (Firestore sınırı 500).
  static const int maxBatchWrites = 450;

  final FirebaseFirestore _firestore;
  final NotificationRepository _notifications;

  CollectionReference<Map<String, dynamic>> get _programs =>
      _firestore.collection(Collections.workoutPrograms);
  CollectionReference<Map<String, dynamic>> get _rows =>
      _firestore.collection(Collections.programExercises);

  static List<WorkoutProgram> _programsFrom(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs) WorkoutProgram.fromMap(doc.id, doc.data()),
  ];

  static List<ProgramExercise> _rowsFrom(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs)
      ProgramExercise.fromMap(doc.id, doc.data()),
  ]..sort(_byDayAndOrder);

  static int _byDayAndOrder(ProgramExercise a, ProgramExercise b) {
    final byDay = a.dayNumber.compareTo(b.dayNumber);
    return byDay != 0 ? byDay : a.orderIndex.compareTo(b.orderIndex);
  }

  /// Antrenörün gördüğü: öğrencinin bütün programları (etkin üstte, sonra
  /// taslaklar ve arşivlenenler); canlı dinlenir. Sorgu üyeyi belirtir;
  /// Security Rules üyenin antrenörün etkin öğrencisi olmasını ister.
  Stream<List<WorkoutProgram>> watchMemberPrograms(String memberId) {
    return _programs
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map((snapshot) => WorkoutUtils.sortPrograms(_programsFrom(snapshot)))
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Üyenin gördüğü: kendi etkin programı; yoksa null. Sorgu durumu da
  /// belirtir; böylece taslaklar sorguya hiç girmez ve Security Rules sorguya
  /// izin verir.
  // BR-WRK-10
  Stream<WorkoutProgram?> watchActiveProgram(String memberId) {
    return _programs
        .where('memberId', isEqualTo: memberId)
        .where('status', isEqualTo: ProgramStatus.active.value)
        .snapshots()
        .map((snapshot) {
          final programs = WorkoutUtils.sortPrograms(_programsFrom(snapshot));
          return programs.isEmpty ? null : programs.first;
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Tek bir programı canlı dinler; kayıt yoksa null yayar.
  Stream<WorkoutProgram?> watchProgram(String programId) {
    return _programs
        .doc(programId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null
              ? null
              : WorkoutProgram.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Programın satırları: güne, sonra gün içindeki sıraya göre; canlı
  /// dinlenir. Sorgu üyeyi de belirtir (Security Rules kararını satırdaki
  /// `memberId` alanına göre verir); sıralama istemcide yapılır.
  Stream<List<ProgramExercise>> watchRows({
    required String programId,
    required String memberId,
  }) {
    return _rowsQuery(programId, memberId)
        .snapshots()
        .map(_rowsFrom)
        .handleError((Object error) => throw mapFailure(error));
  }

  Query<Map<String, dynamic>> _rowsQuery(String programId, String memberId) =>
      _rows
          .where('programId', isEqualTo: programId)
          .where('memberId', isEqualTo: memberId);

  Future<List<ProgramExercise>> _fetchRows(WorkoutProgram program) async =>
      _rowsFrom(await _rowsQuery(program.id, program.memberId).get());

  /// Programın güncel kaydını okur; arşivlenmişse değişiklik reddedilir.
  // BR-WRK-05
  Future<WorkoutProgram> _editable(String programId) async {
    final snapshot = await _programs.doc(programId).get();
    final data = snapshot.data();
    if (data == null) throw const NotFoundFailure();
    final program = WorkoutProgram.fromMap(snapshot.id, data);
    if (program.status == ProgramStatus.archived) {
      throw const ValidationFailure(archivedMessage);
    }
    return program;
  }

  /// Öğrenci için taslak program oluşturur; programın kimliğini döndürür.
  /// Program yalnızca antrenörün etkin öğrencisi için oluşturulabilir.
  // BR-WRK-04
  Future<String> createProgram({
    required AppUser actor,
    required String memberId,
    required String memberName,
    required String title,
    required ProgramGoal goal,
    required int daysPerWeek,
    required DateTime startDate,
    DateTime? endDate,
    String? description,
  }) async {
    final gymId = actor.gymId;
    try {
      // İlişki kimliğiyle değil sorguyla aranır (kayıt yokken kimlikle okuma
      // reddedilir).
      final links = await _firestore
          .collection(Collections.trainerClients)
          .where('trainerId', isEqualTo: actor.id)
          .where('memberId', isEqualTo: memberId)
          .get();
      final isClient = links.docs.any(
        (doc) => doc.data()['status'] == ClientStatus.active.value,
      );
      if (gymId == null || !isClient) {
        throw const ValidationFailure(notClientMessage);
      }
      final document = _programs.doc();
      final text = description?.trim() ?? '';
      final program = WorkoutProgram(
        id: document.id,
        gymId: gymId,
        trainerId: actor.id,
        trainerName: actor.fullName,
        memberId: memberId,
        memberName: memberName,
        title: title.trim(),
        goal: goal,
        daysPerWeek: daysPerWeek,
        startDate: startDate,
        endDate: endDate,
        description: text.isEmpty ? null : text,
        status: ProgramStatus.draft,
      );
      await document.set({
        ...program.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return document.id;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Programın başlık bilgilerini günceller. Haftalık gün sayısı azaltıldıysa
  /// kaldırılan günlerin satırları aynı toplu yazmada silinir; onayı ekran
  /// alır.
  // BR-WRK-08
  Future<void> updateHeader({
    required String programId,
    required String title,
    required ProgramGoal goal,
    required int daysPerWeek,
    required DateTime startDate,
    DateTime? endDate,
    String? description,
  }) async {
    try {
      final program = await _editable(programId);
      final text = description?.trim() ?? '';
      final batch = _firestore.batch();
      batch.update(_programs.doc(programId), {
        'title': title.trim(),
        'goal': goal.value,
        'daysPerWeek': daysPerWeek,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': endDate == null
            ? FieldValue.delete()
            : Timestamp.fromDate(endDate),
        'description': text.isEmpty ? FieldValue.delete() : text,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (daysPerWeek < program.daysPerWeek) {
        for (final row in await _fetchRows(program)) {
          if (row.dayNumber > daysPerWeek) batch.delete(_rows.doc(row.id));
        }
      }
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Bir güne egzersiz satırı ekler; satır günün sonuna eklenir. Salon,
  /// antrenör ve üye programdan; egzersizin adı ve kas grubu katalogdan
  /// kopyalanır. Böylece kurallar ek okuma yapmadan karar verir ve egzersiz
  /// sonradan değişse de satır etkilenmez.
  Future<void> addRow({
    required String programId,
    required int dayNumber,
    required String dayTitle,
    required Exercise exercise,
    required int sets,
    required String reps,
    required int restSeconds,
    double? weightKg,
    String? note,
  }) async {
    try {
      final program = await _editable(programId);
      final dayRows = WorkoutUtils.rowsOfDay(
        await _fetchRows(program),
        dayNumber,
      );
      final text = note?.trim() ?? '';
      final row = ProgramExercise(
        id: '',
        programId: program.id,
        gymId: program.gymId,
        trainerId: program.trainerId,
        memberId: program.memberId,
        dayNumber: dayNumber,
        dayTitle: dayTitle.trim(),
        orderIndex: dayRows.isEmpty ? 0 : dayRows.last.orderIndex + 1,
        exerciseId: exercise.id,
        exerciseName: exercise.name,
        muscleGroup: exercise.muscleGroup,
        sets: sets,
        reps: reps.trim(),
        restSeconds: restSeconds,
        weightKg: weightKg,
        note: text.isEmpty ? null : text,
      );
      await _rows.add({
        ...row.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Satırın set, tekrar, dinlenme, ağırlık ve notunu günceller.
  Future<void> updateRow({
    required ProgramExercise row,
    required int sets,
    required String reps,
    required int restSeconds,
    double? weightKg,
    String? note,
  }) async {
    try {
      await _editable(row.programId);
      final text = note?.trim() ?? '';
      await _rows.doc(row.id).update({
        'sets': sets,
        'reps': reps.trim(),
        'restSeconds': restSeconds,
        'weightKg': weightKg ?? FieldValue.delete(),
        'note': text.isEmpty ? FieldValue.delete() : text,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  Future<void> deleteRow(ProgramExercise row) async {
    try {
      await _editable(row.programId);
      await _rows.doc(row.id).delete();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Bir günün başlığını değiştirir. Başlık satırlarda tutulduğu için o günün
  /// bütün satırları tek toplu yazmada güncellenir.
  Future<void> renameDay({
    required String programId,
    required int dayNumber,
    required String dayTitle,
  }) async {
    try {
      final program = await _editable(programId);
      final batch = _firestore.batch();
      for (final row in WorkoutUtils.rowsOfDay(
        await _fetchRows(program),
        dayNumber,
      )) {
        batch.update(_rows.doc(row.id), {
          'dayTitle': dayTitle.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// İki satırın sırasını tek toplu yazmada yer değiştirir (yukarı ya da
  /// aşağı taşıma). Yarım kalırsa iki satır aynı sıraya düşerdi.
  // BR-WRK-09
  Future<void> swapRows(ProgramExercise first, ProgramExercise second) async {
    try {
      await _editable(first.programId);
      final batch = _firestore.batch();
      batch.update(_rows.doc(first.id), {
        'orderIndex': second.orderIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.update(_rows.doc(second.id), {
        'orderIndex': first.orderIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Taslak programı yayınlar. Tek toplu yazmadır: üyenin mevcut etkin
  /// programı `archived`, bu program `active` yapılır ve üyeye bildirim
  /// gider. Bir üyenin tek etkin programı olur.
  // BR-WRK-06, BR-WRK-07
  Future<void> publish({
    required AppUser actor,
    required String programId,
  }) async {
    try {
      final program = await _editable(programId);
      if (!WorkoutUtils.allowedTransitions(program.status)
          .contains(ProgramStatus.active)) {
        throw const ValidationFailure(statusChangedMessage);
      }
      if (!WorkoutUtils.canPublish(program, await _fetchRows(program))) {
        throw const ValidationFailure(WorkoutUtils.publishBlockedMessage);
      }
      final current = await _programs
          .where('memberId', isEqualTo: program.memberId)
          .where('status', isEqualTo: ProgramStatus.active.value)
          .get();
      final batch = _firestore.batch();
      for (final doc in current.docs) {
        if (doc.id == program.id) continue;
        batch.update(doc.reference, {
          'status': ProgramStatus.archived.value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      batch.update(_programs.doc(program.id), {
        'status': ProgramStatus.active.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _notifications.addToBatch(
        batch,
        userId: program.memberId,
        gymId: program.gymId,
        type: NotificationType.programAssigned,
        title: 'Yeni antrenman programınız hazır',
        body:
            '${actor.fullName} sizin için "${program.title}" programını '
            'hazırladı.',
        relatedType: Collections.workoutPrograms,
        relatedId: program.id,
        createdBy: actor.id,
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Programı arşivler (taslak ya da etkin). Arşivlenmiş program geri
  /// açılamaz ve değiştirilemez.
  // BR-WRK-05
  Future<void> archive(String programId) async {
    try {
      await _editable(programId);
      await _programs.doc(programId).update({
        'status': ProgramStatus.archived.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
