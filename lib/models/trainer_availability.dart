// P-2.4 – `trainer_availability` koleksiyonunun modeli (docs/04, Bölüm 4.11)
import 'map_readers.dart';

/// Haftalık müsaitlik aralıkları.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class TrainerAvailability {
  const TrainerAvailability({
    required this.id,
    required this.gymId,
    required this.trainerId,
    required this.weekday,
    required this.startTime,
    required this.endTime,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory TrainerAvailability.fromMap(String id, Map<String, dynamic> data) {
    return TrainerAvailability(
      id: id,
      gymId: readString(data, 'gymId'),
      trainerId: readString(data, 'trainerId'),
      weekday: readInt(data, 'weekday'),
      startTime: readString(data, 'startTime'),
      endTime: readString(data, 'endTime'),
      isActive: readBool(data, 'isActive'),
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

  /// 1 = Pazartesi … 7 = Pazar.
  final int weekday;

  /// `HH:mm`.
  final String startTime;

  /// `HH:mm`; başlangıçtan sonra.
  final String endTime;

  /// Geçici olarak kapatılabilir.
  final bool isActive;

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
      'weekday': weekday,
      'startTime': startTime,
      'endTime': endTime,
      'isActive': isActive,
    };
  }

  TrainerAvailability copyWith({
    String? gymId,
    String? trainerId,
    int? weekday,
    String? startTime,
    String? endTime,
    bool? isActive,
  }) {
    return TrainerAvailability(
      id: id,
      gymId: gymId ?? this.gymId,
      trainerId: trainerId ?? this.trainerId,
      weekday: weekday ?? this.weekday,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
