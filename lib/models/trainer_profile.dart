// P-2.4 – `trainer_profiles` koleksiyonunun modeli (docs/04, Bölüm 4.10)
import 'enums.dart';
import 'map_readers.dart';

/// Antrenörün herkese görünen profili.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class TrainerProfile {
  const TrainerProfile({
    required this.id,
    required this.gymId,
    required this.userId,
    required this.fullName,
    required this.fullNameLower,
    required this.specialties,
    required this.experienceYears,
    required this.isAcceptingClients,
    required this.isActive,
    this.bio,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory TrainerProfile.fromMap(String id, Map<String, dynamic> data) {
    return TrainerProfile(
      id: id,
      gymId: readString(data, 'gymId'),
      userId: readString(data, 'userId'),
      fullName: readString(data, 'fullName'),
      fullNameLower: readString(data, 'fullNameLower'),
      specialties: [
        for (final value in readStringList(data, 'specialties'))
          if (Specialty.values.any((item) => item.value == value))
            Specialty.fromValue(value),
      ],
      experienceYears: readInt(data, 'experienceYears'),
      isAcceptingClients: readBool(data, 'isAcceptingClients'),
      isActive: readBool(data, 'isActive'),
      bio: readStringOrNull(data, 'bio'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; antrenörün `uid`'sidir.
  final String id;

  /// Salon.
  final String gymId;

  /// Antrenörün `uid`'si.
  final String userId;

  /// Ad soyad (kopya).
  final String fullName;

  /// Arama için küçük harfli ad.
  final String fullNameLower;

  /// Tanıtım yazısı.
  final String? bio;

  /// Uzmanlık alanı; boş olabilir.
  final List<Specialty> specialties;

  /// Deneyim yılı.
  final int experienceYears;

  /// Yeni öğrenci kabul ediyor mu.
  final bool isAcceptingClients;

  /// Antrenörlükten çıkarıldıysa `false`.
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
      'userId': userId,
      'fullName': fullName,
      'fullNameLower': fullNameLower,
      if (bio != null) 'bio': bio,
      'specialties': [for (final item in specialties) item.value],
      'experienceYears': experienceYears,
      'isAcceptingClients': isAcceptingClients,
      'isActive': isActive,
    };
  }

  TrainerProfile copyWith({
    String? gymId,
    String? userId,
    String? fullName,
    String? fullNameLower,
    String? bio,
    List<Specialty>? specialties,
    int? experienceYears,
    bool? isAcceptingClients,
    bool? isActive,
  }) {
    return TrainerProfile(
      id: id,
      gymId: gymId ?? this.gymId,
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      fullNameLower: fullNameLower ?? this.fullNameLower,
      bio: bio ?? this.bio,
      specialties: specialties ?? this.specialties,
      experienceYears: experienceYears ?? this.experienceYears,
      isAcceptingClients: isAcceptingClients ?? this.isAcceptingClients,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
