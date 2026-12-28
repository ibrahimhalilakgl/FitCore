// P-2.5 – `workout_logs` koleksiyonunun modeli (docs/04, Bölüm 4.19)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'map_readers.dart';

/// Üyenin yaptığı antrenmanın kaydı.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class WorkoutLog {
  const WorkoutLog({
    required this.id,
    required this.memberId,
    required this.programId,
    required this.programTitle,
    required this.dayNumber,
    required this.dayTitle,
    required this.performedAt,
    required this.durationMinutes,
    required this.completedExerciseCount,
    required this.totalExerciseCount,
    this.difficultyRating,
    this.note,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory WorkoutLog.fromMap(String id, Map<String, dynamic> data) {
    return WorkoutLog(
      id: id,
      memberId: readString(data, 'memberId'),
      programId: readString(data, 'programId'),
      programTitle: readString(data, 'programTitle'),
      dayNumber: readInt(data, 'dayNumber'),
      dayTitle: readString(data, 'dayTitle'),
      performedAt: readDate(data, 'performedAt'),
      durationMinutes: readInt(data, 'durationMinutes'),
      completedExerciseCount: readInt(data, 'completedExerciseCount'),
      totalExerciseCount: readInt(data, 'totalExerciseCount'),
      difficultyRating: readIntOrNull(data, 'difficultyRating'),
      note: readStringOrNull(data, 'note'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Antrenmanı yapan üye.
  final String memberId;

  /// İlgili program.
  final String programId;

  /// Program başlığı (kopya).
  final String programTitle;

  /// Programın hangi günü.
  final int dayNumber;

  /// Gün başlığı (kopya).
  final String dayTitle;

  /// Antrenman zamanı.
  final DateTime performedAt;

  /// Süre.
  final int durationMinutes;

  /// Tamamlanan egzersiz sayısı.
  final int completedExerciseCount;

  /// O gündeki toplam egzersiz sayısı.
  final int totalExerciseCount;

  /// Üyenin zorluk puanı (1–5).
  final int? difficultyRating;

  /// Not.
  final String? note;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'memberId': memberId,
      'programId': programId,
      'programTitle': programTitle,
      'dayNumber': dayNumber,
      'dayTitle': dayTitle,
      'performedAt': Timestamp.fromDate(performedAt),
      'durationMinutes': durationMinutes,
      'completedExerciseCount': completedExerciseCount,
      'totalExerciseCount': totalExerciseCount,
      if (difficultyRating != null) 'difficultyRating': difficultyRating,
      if (note != null) 'note': note,
    };
  }

  WorkoutLog copyWith({
    String? memberId,
    String? programId,
    String? programTitle,
    int? dayNumber,
    String? dayTitle,
    DateTime? performedAt,
    int? durationMinutes,
    int? completedExerciseCount,
    int? totalExerciseCount,
    int? difficultyRating,
    String? note,
  }) {
    return WorkoutLog(
      id: id,
      memberId: memberId ?? this.memberId,
      programId: programId ?? this.programId,
      programTitle: programTitle ?? this.programTitle,
      dayNumber: dayNumber ?? this.dayNumber,
      dayTitle: dayTitle ?? this.dayTitle,
      performedAt: performedAt ?? this.performedAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      completedExerciseCount:
          completedExerciseCount ?? this.completedExerciseCount,
      totalExerciseCount: totalExerciseCount ?? this.totalExerciseCount,
      difficultyRating: difficultyRating ?? this.difficultyRating,
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
