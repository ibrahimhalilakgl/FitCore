// P-2.5 – `program_exercises` koleksiyonunun modeli (docs/04, Bölüm 4.18)
import 'enums.dart';
import 'map_readers.dart';

/// Programın gün ve egzersiz satırları.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class ProgramExercise {
  const ProgramExercise({
    required this.id,
    required this.programId,
    required this.gymId,
    required this.trainerId,
    required this.memberId,
    required this.dayNumber,
    required this.dayTitle,
    required this.orderIndex,
    required this.exerciseId,
    required this.exerciseName,
    required this.muscleGroup,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    this.weightKg,
    this.note,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory ProgramExercise.fromMap(String id, Map<String, dynamic> data) {
    return ProgramExercise(
      id: id,
      programId: readString(data, 'programId'),
      gymId: readString(data, 'gymId'),
      trainerId: readString(data, 'trainerId'),
      memberId: readString(data, 'memberId'),
      dayNumber: readInt(data, 'dayNumber'),
      dayTitle: readString(data, 'dayTitle'),
      orderIndex: readInt(data, 'orderIndex'),
      exerciseId: readString(data, 'exerciseId'),
      exerciseName: readString(data, 'exerciseName'),
      muscleGroup: MuscleGroup.fromValue(readStringOrNull(data, 'muscleGroup')),
      sets: readInt(data, 'sets'),
      reps: readString(data, 'reps'),
      restSeconds: readInt(data, 'restSeconds'),
      weightKg: readDoubleOrNull(data, 'weightKg'),
      note: readStringOrNull(data, 'note'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Ait olduğu program.
  final String programId;

  /// Salon (kopya).
  final String gymId;

  /// Antrenör (kopya).
  final String trainerId;

  /// Üye (kopya).
  final String memberId;

  /// Programın kaçıncı günü (1–7).
  final int dayNumber;

  /// Gün başlığı: "Göğüs ve Arka Kol".
  final String dayTitle;

  /// Gün içindeki sıra.
  final int orderIndex;

  /// Katalogdaki egzersiz.
  final String exerciseId;

  /// Egzersiz adı (kopya).
  final String exerciseName;

  /// Kas grubu (kopya).
  final MuscleGroup muscleGroup;

  /// Set sayısı.
  final int sets;

  /// Tekrar: "12" ya da "8-12".
  final String reps;

  /// Setler arası dinlenme.
  final int restSeconds;

  /// Önerilen ağırlık.
  final double? weightKg;

  /// Antrenör notu.
  final String? note;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'programId': programId,
      'gymId': gymId,
      'trainerId': trainerId,
      'memberId': memberId,
      'dayNumber': dayNumber,
      'dayTitle': dayTitle,
      'orderIndex': orderIndex,
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'muscleGroup': muscleGroup.value,
      'sets': sets,
      'reps': reps,
      'restSeconds': restSeconds,
      if (weightKg != null) 'weightKg': weightKg,
      if (note != null) 'note': note,
    };
  }

  ProgramExercise copyWith({
    String? programId,
    String? gymId,
    String? trainerId,
    String? memberId,
    int? dayNumber,
    String? dayTitle,
    int? orderIndex,
    String? exerciseId,
    String? exerciseName,
    MuscleGroup? muscleGroup,
    int? sets,
    String? reps,
    int? restSeconds,
    double? weightKg,
    String? note,
  }) {
    return ProgramExercise(
      id: id,
      programId: programId ?? this.programId,
      gymId: gymId ?? this.gymId,
      trainerId: trainerId ?? this.trainerId,
      memberId: memberId ?? this.memberId,
      dayNumber: dayNumber ?? this.dayNumber,
      dayTitle: dayTitle ?? this.dayTitle,
      orderIndex: orderIndex ?? this.orderIndex,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      sets: sets ?? this.sets,
      reps: reps ?? this.reps,
      restSeconds: restSeconds ?? this.restSeconds,
      weightKg: weightKg ?? this.weightKg,
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
