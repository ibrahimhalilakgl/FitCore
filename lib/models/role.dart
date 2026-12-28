// P-2.2 – `roles` koleksiyonunun modeli (docs/04, Bölüm 4.2)
import 'map_readers.dart';

/// Rolün adı ve yetki listesi.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class Role {
  const Role({
    required this.id,
    required this.name,
    required this.description,
    required this.permissions,
    required this.isSystem,
    required this.sortOrder,
    this.updatedBy,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory Role.fromMap(String id, Map<String, dynamic> data) {
    return Role(
      id: id,
      name: readString(data, 'name'),
      description: readString(data, 'description'),
      permissions: readStringList(data, 'permissions'),
      isSystem: readBool(data, 'isSystem'),
      sortOrder: readInt(data, 'sortOrder'),
      updatedBy: readStringOrNull(data, 'updatedBy'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; rol kodudur (`super_admin`, `gym_owner`, `trainer`, `member`).
  final String id;

  /// Görünen ad: "Salon Yöneticisi".
  final String name;

  /// Rolün kısa açıklaması.
  final String description;

  /// Yetki kodları (`06`, Bölüm 4).
  final List<String> permissions;

  /// `true` ise yetkileri düzenlenemez (yalnızca `super_admin`).
  final bool isSystem;

  /// Listeleme sırası.
  final int sortOrder;

  /// Son düzenleyen kullanıcı.
  final String? updatedBy;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'permissions': permissions,
      'isSystem': isSystem,
      'sortOrder': sortOrder,
      if (updatedBy != null) 'updatedBy': updatedBy,
    };
  }

  Role copyWith({
    String? name,
    String? description,
    List<String>? permissions,
    bool? isSystem,
    int? sortOrder,
    String? updatedBy,
  }) {
    return Role(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      permissions: permissions ?? this.permissions,
      isSystem: isSystem ?? this.isSystem,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedBy: updatedBy ?? this.updatedBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
