// P-2.5 – `body_measurements` koleksiyonunun modeli (docs/04, Bölüm 4.22)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Vücut ölçümleri.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.memberId,
    required this.measuredAt,
    required this.weightKg,
    required this.recordedBy,
    required this.recordedByRole,
    this.bodyFatPercent,
    this.muscleMassKg,
    this.chestCm,
    this.waistCm,
    this.hipCm,
    this.armCm,
    this.thighCm,
    this.note,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory BodyMeasurement.fromMap(String id, Map<String, dynamic> data) {
    return BodyMeasurement(
      id: id,
      memberId: readString(data, 'memberId'),
      measuredAt: readDate(data, 'measuredAt'),
      weightKg: readDouble(data, 'weightKg'),
      recordedBy: readString(data, 'recordedBy'),
      recordedByRole: UserRole.fromValue(
        readStringOrNull(data, 'recordedByRole'),
      ),
      bodyFatPercent: readDoubleOrNull(data, 'bodyFatPercent'),
      muscleMassKg: readDoubleOrNull(data, 'muscleMassKg'),
      chestCm: readDoubleOrNull(data, 'chestCm'),
      waistCm: readDoubleOrNull(data, 'waistCm'),
      hipCm: readDoubleOrNull(data, 'hipCm'),
      armCm: readDoubleOrNull(data, 'armCm'),
      thighCm: readDoubleOrNull(data, 'thighCm'),
      note: readStringOrNull(data, 'note'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Ölçümün sahibi üye.
  final String memberId;

  /// Ölçüm tarihi.
  final DateTime measuredAt;

  /// Kilo.
  final double weightKg;

  /// Yağ oranı.
  final double? bodyFatPercent;

  /// Kas kütlesi.
  final double? muscleMassKg;

  /// Göğüs çevresi.
  final double? chestCm;

  /// Bel çevresi.
  final double? waistCm;

  /// Kalça çevresi.
  final double? hipCm;

  /// Kol çevresi.
  final double? armCm;

  /// Bacak çevresi.
  final double? thighCm;

  /// Not.
  final String? note;

  /// Kaydı giren kullanıcı.
  final String recordedBy;

  /// `member` ya da `trainer`.
  final UserRole recordedByRole;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'memberId': memberId,
      'measuredAt': Timestamp.fromDate(measuredAt),
      'weightKg': weightKg,
      if (bodyFatPercent != null) 'bodyFatPercent': bodyFatPercent,
      if (muscleMassKg != null) 'muscleMassKg': muscleMassKg,
      if (chestCm != null) 'chestCm': chestCm,
      if (waistCm != null) 'waistCm': waistCm,
      if (hipCm != null) 'hipCm': hipCm,
      if (armCm != null) 'armCm': armCm,
      if (thighCm != null) 'thighCm': thighCm,
      if (note != null) 'note': note,
      'recordedBy': recordedBy,
      'recordedByRole': recordedByRole.value,
    };
  }

  BodyMeasurement copyWith({
    String? memberId,
    DateTime? measuredAt,
    double? weightKg,
    double? bodyFatPercent,
    double? muscleMassKg,
    double? chestCm,
    double? waistCm,
    double? hipCm,
    double? armCm,
    double? thighCm,
    String? note,
    String? recordedBy,
    UserRole? recordedByRole,
  }) {
    return BodyMeasurement(
      id: id,
      memberId: memberId ?? this.memberId,
      measuredAt: measuredAt ?? this.measuredAt,
      weightKg: weightKg ?? this.weightKg,
      bodyFatPercent: bodyFatPercent ?? this.bodyFatPercent,
      muscleMassKg: muscleMassKg ?? this.muscleMassKg,
      chestCm: chestCm ?? this.chestCm,
      waistCm: waistCm ?? this.waistCm,
      hipCm: hipCm ?? this.hipCm,
      armCm: armCm ?? this.armCm,
      thighCm: thighCm ?? this.thighCm,
      note: note ?? this.note,
      recordedBy: recordedBy ?? this.recordedBy,
      recordedByRole: recordedByRole ?? this.recordedByRole,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
