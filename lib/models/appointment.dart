// P-2.4 – `appointments` koleksiyonunun modeli (docs/04, Bölüm 4.13)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// PT randevuları.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class Appointment {
  const Appointment({
    required this.id,
    required this.gymId,
    required this.trainerId,
    required this.trainerName,
    required this.memberId,
    required this.memberName,
    required this.membershipId,
    required this.startAt,
    required this.endAt,
    required this.slotKey,
    required this.status,
    this.memberNote,
    this.responseNote,
    this.cancelledBy,
    this.cancelReason,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory Appointment.fromMap(String id, Map<String, dynamic> data) {
    return Appointment(
      id: id,
      gymId: readString(data, 'gymId'),
      trainerId: readString(data, 'trainerId'),
      trainerName: readString(data, 'trainerName'),
      memberId: readString(data, 'memberId'),
      memberName: readString(data, 'memberName'),
      membershipId: readString(data, 'membershipId'),
      startAt: readDate(data, 'startAt'),
      endAt: readDate(data, 'endAt'),
      slotKey: readString(data, 'slotKey'),
      status: AppointmentStatus.fromValue(readStringOrNull(data, 'status')),
      memberNote: readStringOrNull(data, 'memberNote'),
      responseNote: readStringOrNull(data, 'responseNote'),
      cancelledBy: readStringOrNull(data, 'cancelledBy'),
      cancelReason: readStringOrNull(data, 'cancelReason'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon.
  final String gymId;

  /// Antrenör.
  final String trainerId;

  /// Antrenörün adı (kopya).
  final String trainerName;

  /// Üye.
  final String memberId;

  /// Üyenin adı (kopya).
  final String memberName;

  /// Talep anında geçerli üyelik.
  final String membershipId;

  /// Ders başlangıcı.
  final DateTime startAt;

  /// Ders bitişi.
  final DateTime endAt;

  /// Başlangıcın UTC karşılığı, `yyyyMMddHHmm`.
  final String slotKey;

  /// Randevu durumu.
  final AppointmentStatus status;

  /// Üyenin talep notu.
  final String? memberNote;

  /// Antrenörün yanıt notu.
  final String? responseNote;

  /// İptal eden kullanıcı.
  final String? cancelledBy;

  /// İptal nedeni.
  final String? cancelReason;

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
      'membershipId': membershipId,
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'slotKey': slotKey,
      'status': status.value,
      if (memberNote != null) 'memberNote': memberNote,
      if (responseNote != null) 'responseNote': responseNote,
      if (cancelledBy != null) 'cancelledBy': cancelledBy,
      if (cancelReason != null) 'cancelReason': cancelReason,
    };
  }

  Appointment copyWith({
    String? gymId,
    String? trainerId,
    String? trainerName,
    String? memberId,
    String? memberName,
    String? membershipId,
    DateTime? startAt,
    DateTime? endAt,
    String? slotKey,
    AppointmentStatus? status,
    String? memberNote,
    String? responseNote,
    String? cancelledBy,
    String? cancelReason,
  }) {
    return Appointment(
      id: id,
      gymId: gymId ?? this.gymId,
      trainerId: trainerId ?? this.trainerId,
      trainerName: trainerName ?? this.trainerName,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      membershipId: membershipId ?? this.membershipId,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      slotKey: slotKey ?? this.slotKey,
      status: status ?? this.status,
      memberNote: memberNote ?? this.memberNote,
      responseNote: responseNote ?? this.responseNote,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      cancelReason: cancelReason ?? this.cancelReason,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
