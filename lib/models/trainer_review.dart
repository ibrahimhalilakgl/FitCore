// P-2.4 – `trainer_reviews` koleksiyonunun modeli (docs/04, Bölüm 4.15)
import 'map_readers.dart';

/// Antrenör değerlendirmeleri.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class TrainerReview {
  const TrainerReview({
    required this.id,
    required this.gymId,
    required this.trainerId,
    required this.memberId,
    required this.memberName,
    required this.appointmentId,
    required this.rating,
    this.comment,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory TrainerReview.fromMap(String id, Map<String, dynamic> data) {
    return TrainerReview(
      id: id,
      gymId: readString(data, 'gymId'),
      trainerId: readString(data, 'trainerId'),
      memberId: readString(data, 'memberId'),
      memberName: readString(data, 'memberName'),
      appointmentId: readString(data, 'appointmentId'),
      rating: readInt(data, 'rating'),
      comment: readStringOrNull(data, 'comment'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; randevu kimliğidir.
  final String id;

  /// Salon.
  final String gymId;

  /// Değerlendirilen antrenör.
  final String trainerId;

  /// Değerlendiren üye.
  final String memberId;

  /// Üyenin adı (kopya).
  final String memberName;

  /// Tamamlanmış randevu.
  final String appointmentId;

  /// 1–5 arası tam sayı.
  final int rating;

  /// Yorum.
  final String? comment;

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
      'memberId': memberId,
      'memberName': memberName,
      'appointmentId': appointmentId,
      'rating': rating,
      if (comment != null) 'comment': comment,
    };
  }

  TrainerReview copyWith({
    String? gymId,
    String? trainerId,
    String? memberId,
    String? memberName,
    String? appointmentId,
    int? rating,
    String? comment,
  }) {
    return TrainerReview(
      id: id,
      gymId: gymId ?? this.gymId,
      trainerId: trainerId ?? this.trainerId,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      appointmentId: appointmentId ?? this.appointmentId,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
