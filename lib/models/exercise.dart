// P-2.5 – `exercises` koleksiyonunun modeli (docs/04, Bölüm 4.16)
import 'enums.dart';
import 'map_readers.dart';

/// Egzersiz kataloğu.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class Exercise {
  const Exercise({
    required this.id,
    required this.gymId,
    required this.name,
    required this.nameLower,
    required this.muscleGroup,
    required this.equipment,
    required this.difficulty,
    required this.isActive,
    required this.createdBy,
    this.description,
    this.videoUrl,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory Exercise.fromMap(String id, Map<String, dynamic> data) {
    return Exercise(
      id: id,
      gymId: readString(data, 'gymId'),
      name: readString(data, 'name'),
      nameLower: readString(data, 'nameLower'),
      muscleGroup: MuscleGroup.fromValue(readStringOrNull(data, 'muscleGroup')),
      equipment: Equipment.fromValue(readStringOrNull(data, 'equipment')),
      difficulty: Difficulty.fromValue(readStringOrNull(data, 'difficulty')),
      isActive: readBool(data, 'isActive'),
      createdBy: readString(data, 'createdBy'),
      description: readStringOrNull(data, 'description'),
      videoUrl: readStringOrNull(data, 'videoUrl'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon kimliği ya da `"global"`.
  final String gymId;

  /// Egzersiz adı.
  final String name;

  /// Arama için küçük harfli ad.
  final String nameLower;

  /// Kas grubu.
  final MuscleGroup muscleGroup;

  /// Ekipman.
  final Equipment equipment;

  /// Zorluk.
  final Difficulty difficulty;

  /// Nasıl yapılır.
  final String? description;

  /// Anlatım videosu bağlantısı.
  final String? videoUrl;

  /// `false` ise yeni programlarda seçilemez.
  final bool isActive;

  /// Ekleyen kullanıcı.
  final String createdBy;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'name': name,
      'nameLower': nameLower,
      'muscleGroup': muscleGroup.value,
      'equipment': equipment.value,
      'difficulty': difficulty.value,
      if (description != null) 'description': description,
      if (videoUrl != null) 'videoUrl': videoUrl,
      'isActive': isActive,
      'createdBy': createdBy,
    };
  }

  Exercise copyWith({
    String? gymId,
    String? name,
    String? nameLower,
    MuscleGroup? muscleGroup,
    Equipment? equipment,
    Difficulty? difficulty,
    String? description,
    String? videoUrl,
    bool? isActive,
    String? createdBy,
  }) {
    return Exercise(
      id: id,
      gymId: gymId ?? this.gymId,
      name: name ?? this.name,
      nameLower: nameLower ?? this.nameLower,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      equipment: equipment ?? this.equipment,
      difficulty: difficulty ?? this.difficulty,
      description: description ?? this.description,
      videoUrl: videoUrl ?? this.videoUrl,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
