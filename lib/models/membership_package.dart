// P-2.3 – `membership_packages` koleksiyonunun modeli (docs/04, Bölüm 4.6)
import 'map_readers.dart';

/// Salonun sattığı üyelik paketleri.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class MembershipPackage {
  const MembershipPackage({
    required this.id,
    required this.gymId,
    required this.name,
    required this.durationDays,
    required this.price,
    required this.isActive,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory MembershipPackage.fromMap(String id, Map<String, dynamic> data) {
    return MembershipPackage(
      id: id,
      gymId: readString(data, 'gymId'),
      name: readString(data, 'name'),
      durationDays: readInt(data, 'durationDays'),
      price: readDouble(data, 'price'),
      isActive: readBool(data, 'isActive'),
      description: readStringOrNull(data, 'description'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon.
  final String gymId;

  /// Paket adı: "3 Aylık".
  final String name;

  /// Açıklama.
  final String? description;

  /// Süre (gün).
  final int durationDays;

  /// Fiyat.
  final double price;

  /// `false` ise yeni satışta görünmez.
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
      'name': name,
      if (description != null) 'description': description,
      'durationDays': durationDays,
      'price': price,
      'isActive': isActive,
    };
  }

  MembershipPackage copyWith({
    String? gymId,
    String? name,
    String? description,
    int? durationDays,
    double? price,
    bool? isActive,
  }) {
    return MembershipPackage(
      id: id,
      gymId: gymId ?? this.gymId,
      name: name ?? this.name,
      description: description ?? this.description,
      durationDays: durationDays ?? this.durationDays,
      price: price ?? this.price,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
