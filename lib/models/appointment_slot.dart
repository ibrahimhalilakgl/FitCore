// P-2.4 – `appointment_slots` koleksiyonunun modeli (docs/04, Bölüm 4.14)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'map_readers.dart';

/// Dolu randevu saatlerinin kilidi.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class AppointmentSlot {
  const AppointmentSlot({
    required this.id,
    required this.gymId,
    required this.trainerId,
    required this.memberId,
    required this.appointmentId,
    required this.slotKey,
    required this.startAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory AppointmentSlot.fromMap(String id, Map<String, dynamic> data) {
    return AppointmentSlot(
      id: id,
      gymId: readString(data, 'gymId'),
      trainerId: readString(data, 'trainerId'),
      memberId: readString(data, 'memberId'),
      appointmentId: readString(data, 'appointmentId'),
      slotKey: readString(data, 'slotKey'),
      startAt: readDate(data, 'startAt'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; `{trainerId}_{slotKey}` biçimindedir.
  final String id;

  /// Salon.
  final String gymId;

  /// Antrenör.
  final String trainerId;

  /// Saati tutan üye.
  final String memberId;

  /// İlgili randevu.
  final String appointmentId;

  /// Randevudaki ile aynı.
  final String slotKey;

  /// Ders başlangıcı.
  final DateTime startAt;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Antrenörün bir saatinin kilit kimliği. Aynı kimlikle ikinci kayıt
  /// oluşturulamadığı için aynı saate ikinci randevu alınamaz (K-10).
  static String buildId(String trainerId, String slotKey) =>
      '${trainerId}_$slotKey';

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'trainerId': trainerId,
      'memberId': memberId,
      'appointmentId': appointmentId,
      'slotKey': slotKey,
      'startAt': Timestamp.fromDate(startAt),
    };
  }

  AppointmentSlot copyWith({
    String? gymId,
    String? trainerId,
    String? memberId,
    String? appointmentId,
    String? slotKey,
    DateTime? startAt,
  }) {
    return AppointmentSlot(
      id: id,
      gymId: gymId ?? this.gymId,
      trainerId: trainerId ?? this.trainerId,
      memberId: memberId ?? this.memberId,
      appointmentId: appointmentId ?? this.appointmentId,
      slotKey: slotKey ?? this.slotKey,
      startAt: startAt ?? this.startAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
