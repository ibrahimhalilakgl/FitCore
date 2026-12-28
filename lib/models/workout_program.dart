// P-2.5 – `workout_programs` koleksiyonunun modeli (docs/04, Bölüm 4.17)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Kişiye özel antrenman programı.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class WorkoutProgram {
  const WorkoutProgram({
    required this.id,
    required this.gymId,
    required this.trainerId,
    required this.trainerName,
    required this.memberId,
    required this.memberName,
    required this.title,
    required this.goal,
    required this.daysPerWeek,
    required this.startDate,
    required this.status,
    this.description,
    this.endDate,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory WorkoutProgram.fromMap(String id, Map<String, dynamic> data) {
    return WorkoutProgram(
      id: id,
      gymId: readString(data, 'gymId'),
      trainerId: readString(data, 'trainerId'),
      trainerName: readString(data, 'trainerName'),
      memberId: readString(data, 'memberId'),
      memberName: readString(data, 'memberName'),
      title: readString(data, 'title'),
      goal: ProgramGoal.fromValue(readStringOrNull(data, 'goal')),
      daysPerWeek: readInt(data, 'daysPerWeek'),
      startDate: readDate(data, 'startDate'),
      status: ProgramStatus.fromValue(readStringOrNull(data, 'status')),
      description: readStringOrNull(data, 'description'),
      endDate: readDateOrNull(data, 'endDate'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon.
  final String gymId;

  /// Programı hazırlayan antrenör.
  final String trainerId;

  /// Antrenörün adı (kopya).
  final String trainerName;

  /// Programın sahibi üye.
  final String memberId;

  /// Üyenin adı (kopya).
  final String memberName;

  /// Başlık.
  final String title;

  /// Program hedefi.
  final ProgramGoal goal;

  /// Açıklama.
  final String? description;

  /// Haftalık antrenman günü (1–7).
  final int daysPerWeek;

  /// Başlangıç.
  final DateTime startDate;

  /// Bitiş.
  final DateTime? endDate;

  /// Program durumu.
  final ProgramStatus status;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'trainerId': trainerId,
      'trainerName': trainerName,
      'memberId': memberId,
      'memberName': memberName,
      'title': title,
      'goal': goal.value,
      if (description != null) 'description': description,
      'daysPerWeek': daysPerWeek,
      'startDate': Timestamp.fromDate(startDate),
      if (endDate != null) 'endDate': Timestamp.fromDate(endDate!),
      'status': status.value,
    };
  }

  WorkoutProgram copyWith({
    String? gymId,
    String? trainerId,
    String? trainerName,
    String? memberId,
    String? memberName,
    String? title,
    ProgramGoal? goal,
    String? description,
    int? daysPerWeek,
    DateTime? startDate,
    DateTime? endDate,
    ProgramStatus? status,
  }) {
    return WorkoutProgram(
      id: id,
      gymId: gymId ?? this.gymId,
      trainerId: trainerId ?? this.trainerId,
      trainerName: trainerName ?? this.trainerName,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      title: title ?? this.title,
      goal: goal ?? this.goal,
      description: description ?? this.description,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
