// P-2.5 – `supplements` koleksiyonunun modeli (docs/04, Bölüm 4.20)
import 'enums.dart';
import 'map_readers.dart';

/// Takviye kataloğu.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class Supplement {
  const Supplement({
    required this.id,
    required this.gymId,
    required this.name,
    required this.nameLower,
    required this.category,
    required this.defaultDosage,
    required this.isActive,
    required this.createdBy,
    this.description,
    this.warnings,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory Supplement.fromMap(String id, Map<String, dynamic> data) {
    return Supplement(
      id: id,
      gymId: readString(data, 'gymId'),
      name: readString(data, 'name'),
      nameLower: readString(data, 'nameLower'),
      category: SupplementCategory.fromValue(
        readStringOrNull(data, 'category'),
      ),
      defaultDosage: readString(data, 'defaultDosage'),
      isActive: readBool(data, 'isActive'),
      createdBy: readString(data, 'createdBy'),
      description: readStringOrNull(data, 'description'),
      warnings: readStringOrNull(data, 'warnings'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon kimliği ya da `"global"`.
  final String gymId;

  /// Takviye adı.
  final String name;

  /// Arama için küçük harfli ad.
  final String nameLower;

  /// Takviye kategorisi.
  final SupplementCategory category;

  /// Açıklama.
  final String? description;

  /// Önerilen doz: "Günde 5 g".
  final String defaultDosage;

  /// Uyarı metni.
  final String? warnings;

  /// `false` ise yeni planlarda seçilemez.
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
      'category': category.value,
      if (description != null) 'description': description,
      'defaultDosage': defaultDosage,
      if (warnings != null) 'warnings': warnings,
      'isActive': isActive,
      'createdBy': createdBy,
    };
  }

  Supplement copyWith({
    String? gymId,
    String? name,
    String? nameLower,
    SupplementCategory? category,
    String? description,
    String? defaultDosage,
    String? warnings,
    bool? isActive,
    String? createdBy,
  }) {
    return Supplement(
      id: id,
      gymId: gymId ?? this.gymId,
      name: name ?? this.name,
      nameLower: nameLower ?? this.nameLower,
      category: category ?? this.category,
      description: description ?? this.description,
      defaultDosage: defaultDosage ?? this.defaultDosage,
      warnings: warnings ?? this.warnings,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
