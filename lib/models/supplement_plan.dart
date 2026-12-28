// P-2.5 – `supplement_plans` koleksiyonunun modeli (docs/04, Bölüm 4.21)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Kişiye özel takviye planı.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class SupplementPlan {
  const SupplementPlan({
    required this.id,
    required this.gymId,
    required this.trainerId,
    required this.trainerName,
    required this.memberId,
    required this.memberName,
    required this.title,
    required this.items,
    required this.startDate,
    required this.status,
    this.generalNote,
    this.endDate,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory SupplementPlan.fromMap(String id, Map<String, dynamic> data) {
    return SupplementPlan(
      id: id,
      gymId: readString(data, 'gymId'),
      trainerId: readString(data, 'trainerId'),
      trainerName: readString(data, 'trainerName'),
      memberId: readString(data, 'memberId'),
      memberName: readString(data, 'memberName'),
      title: readString(data, 'title'),
      items: SupplementPlanItem.listFrom(data['items']),
      startDate: readDate(data, 'startDate'),
      status: PlanStatus.fromValue(readStringOrNull(data, 'status')),
      generalNote: readStringOrNull(data, 'generalNote'),
      endDate: readDateOrNull(data, 'endDate'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon.
  final String gymId;

  /// Planı hazırlayan antrenör.
  final String trainerId;

  /// Antrenörün adı (kopya).
  final String trainerName;

  /// Planın sahibi üye.
  final String memberId;

  /// Üyenin adı (kopya).
  final String memberName;

  /// Başlık.
  final String title;

  /// Kalemler; en az bir tane.
  final List<SupplementPlanItem> items;

  /// Genel not.
  final String? generalNote;

  /// Başlangıç.
  final DateTime startDate;

  /// Bitiş.
  final DateTime? endDate;

  /// Plan durumu.
  final PlanStatus status;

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
      'items': [for (final item in items) item.toMap()],
      if (generalNote != null) 'generalNote': generalNote,
      'startDate': Timestamp.fromDate(startDate),
      if (endDate != null) 'endDate': Timestamp.fromDate(endDate!),
      'status': status.value,
    };
  }

  SupplementPlan copyWith({
    String? gymId,
    String? trainerId,
    String? trainerName,
    String? memberId,
    String? memberName,
    String? title,
    List<SupplementPlanItem>? items,
    String? generalNote,
    DateTime? startDate,
    DateTime? endDate,
    PlanStatus? status,
  }) {
    return SupplementPlan(
      id: id,
      gymId: gymId ?? this.gymId,
      trainerId: trainerId ?? this.trainerId,
      trainerName: trainerName ?? this.trainerName,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      title: title ?? this.title,
      items: items ?? this.items,
      generalNote: generalNote ?? this.generalNote,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// Takviye planının bir kalemi (`supplement_plans.items` içindeki her öğe).
class SupplementPlanItem {
  const SupplementPlanItem({
    required this.supplementId,
    required this.supplementName,
    required this.dosage,
    required this.timing,
    this.note,
  });

  factory SupplementPlanItem.fromMap(Map<String, dynamic> data) {
    return SupplementPlanItem(
      supplementId: readString(data, 'supplementId'),
      supplementName: readString(data, 'supplementName'),
      dosage: readString(data, 'dosage'),
      timing: SupplementTiming.fromValue(readStringOrNull(data, 'timing')),
      note: readStringOrNull(data, 'note'),
    );
  }

  /// `supplement_plans.items` dizisini okur; harita olmayan öğeler atlanır.
  static List<SupplementPlanItem> listFrom(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is Map)
          SupplementPlanItem.fromMap({
            for (final entry in item.entries)
              if (entry.key is String) entry.key as String: entry.value,
          }),
    ];
  }

  /// Katalogdaki takviye.
  final String supplementId;

  /// Takviye adı (kopya).
  final String supplementName;

  /// Doz: "Günde 5 g".
  final String dosage;

  /// Kullanım zamanı.
  final SupplementTiming timing;

  /// Antrenör notu.
  final String? note;

  Map<String, dynamic> toMap() {
    return {
      'supplementId': supplementId,
      'supplementName': supplementName,
      'dosage': dosage,
      'timing': timing.value,
      if (note != null) 'note': note,
    };
  }

  SupplementPlanItem copyWith({
    String? supplementId,
    String? supplementName,
    String? dosage,
    SupplementTiming? timing,
    String? note,
  }) {
    return SupplementPlanItem(
      supplementId: supplementId ?? this.supplementId,
      supplementName: supplementName ?? this.supplementName,
      dosage: dosage ?? this.dosage,
      timing: timing ?? this.timing,
      note: note ?? this.note,
    );
  }
}
