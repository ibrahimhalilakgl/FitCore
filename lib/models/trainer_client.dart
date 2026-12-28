// P-2.4 – `trainer_clients` koleksiyonunun modeli (docs/04, Bölüm 4.12)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Antrenör–öğrenci ilişkisi.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class TrainerClient {
  const TrainerClient({
    required this.id,
    required this.gymId,
    required this.trainerId,
    required this.trainerName,
    required this.memberId,
    required this.memberName,
    required this.status,
    required this.source,
    required this.startedAt,
    required this.createdBy,
    this.sourceAppointmentId,
    this.endedAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory TrainerClient.fromMap(String id, Map<String, dynamic> data) {
    return TrainerClient(
      id: id,
      gymId: readString(data, 'gymId'),
      trainerId: readString(data, 'trainerId'),
      trainerName: readString(data, 'trainerName'),
      memberId: readString(data, 'memberId'),
      memberName: readString(data, 'memberName'),
      status: ClientStatus.fromValue(readStringOrNull(data, 'status')),
      source: ClientSource.fromValue(readStringOrNull(data, 'source')),
      startedAt: readDate(data, 'startedAt'),
      createdBy: readString(data, 'createdBy'),
      sourceAppointmentId: readStringOrNull(data, 'sourceAppointmentId'),
      endedAt: readDateOrNull(data, 'endedAt'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; `{trainerId}_{memberId}` biçimindedir.
  final String id;

  /// Salon.
  final String gymId;

  /// Antrenör.
  final String trainerId;

  /// Antrenörün adı (kopya).
  final String trainerName;

  /// Öğrenci.
  final String memberId;

  /// Öğrencinin adı (kopya).
  final String memberName;

  /// İlişki durumu.
  final ClientStatus status;

  /// İlişkinin kaynağı.
  final ClientSource source;

  /// Randevu onayıyla kurulduysa o randevu.
  final String? sourceAppointmentId;

  /// Başlangıç.
  final DateTime startedAt;

  /// Bitiş.
  final DateTime? endedAt;

  /// İlişkiyi kuran kullanıcı.
  final String createdBy;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Antrenör–üye çiftinin kayıt kimliği. Kimlik önceden belli olduğu için
  /// aynı çift için ikinci kayıt oluşturulamaz ve Security Rules ilişkiyi
  /// sorgu yapmadan tek okumayla denetleyebilir.
  static String buildId(String trainerId, String memberId) =>
      '${trainerId}_$memberId';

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
      'status': status.value,
      'source': source.value,
      if (sourceAppointmentId != null)
        'sourceAppointmentId': sourceAppointmentId,
      'startedAt': Timestamp.fromDate(startedAt),
      if (endedAt != null) 'endedAt': Timestamp.fromDate(endedAt!),
      'createdBy': createdBy,
    };
  }

  TrainerClient copyWith({
    String? gymId,
    String? trainerId,
    String? trainerName,
    String? memberId,
    String? memberName,
    ClientStatus? status,
    ClientSource? source,
    String? sourceAppointmentId,
    DateTime? startedAt,
    DateTime? endedAt,
    String? createdBy,
  }) {
    return TrainerClient(
      id: id,
      gymId: gymId ?? this.gymId,
      trainerId: trainerId ?? this.trainerId,
      trainerName: trainerName ?? this.trainerName,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      status: status ?? this.status,
      source: source ?? this.source,
      sourceAppointmentId: sourceAppointmentId ?? this.sourceAppointmentId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
