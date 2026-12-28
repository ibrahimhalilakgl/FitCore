// P-2.3 – `gym_visits` koleksiyonunun modeli (docs/04, Bölüm 4.9)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Salona giriş ve çıkış kayıtları.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class GymVisit {
  const GymVisit({
    required this.id,
    required this.gymId,
    required this.memberId,
    required this.memberName,
    required this.membershipId,
    required this.checkInAt,
    required this.method,
    required this.autoClosed,
    required this.createdBy,
    this.checkOutAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory GymVisit.fromMap(String id, Map<String, dynamic> data) {
    return GymVisit(
      id: id,
      gymId: readString(data, 'gymId'),
      memberId: readString(data, 'memberId'),
      memberName: readString(data, 'memberName'),
      membershipId: readString(data, 'membershipId'),
      checkInAt: readDate(data, 'checkInAt'),
      method: VisitMethod.fromValue(readStringOrNull(data, 'method')),
      autoClosed: readBool(data, 'autoClosed'),
      createdBy: readString(data, 'createdBy'),
      checkOutAt: readDateOrNull(data, 'checkOutAt'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon.
  final String gymId;

  /// Giren üye.
  final String memberId;

  /// Üyenin adı (kopya).
  final String memberName;

  /// Girişte geçerli sayılan üyelik.
  final String membershipId;

  /// Giriş zamanı.
  final DateTime checkInAt;

  /// Çıkış zamanı; `null` ise üye içeridedir.
  final DateTime? checkOutAt;

  /// Giriş yöntemi.
  final VisitMethod method;

  /// Çıkış sistem tarafından kapatıldıysa `true`.
  final bool autoClosed;

  /// Kaydı oluşturan salon yöneticisi.
  final String createdBy;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Üye hâlâ içeride mi? Çıkış zamanı yazılmamışsa giriş kaydı açıktır.
  bool get isOpen => checkOutAt == null;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'memberId': memberId,
      'memberName': memberName,
      'membershipId': membershipId,
      'checkInAt': Timestamp.fromDate(checkInAt),
      if (checkOutAt != null) 'checkOutAt': Timestamp.fromDate(checkOutAt!),
      'method': method.value,
      'autoClosed': autoClosed,
      'createdBy': createdBy,
    };
  }

  GymVisit copyWith({
    String? gymId,
    String? memberId,
    String? memberName,
    String? membershipId,
    DateTime? checkInAt,
    DateTime? checkOutAt,
    VisitMethod? method,
    bool? autoClosed,
    String? createdBy,
  }) {
    return GymVisit(
      id: id,
      gymId: gymId ?? this.gymId,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      membershipId: membershipId ?? this.membershipId,
      checkInAt: checkInAt ?? this.checkInAt,
      checkOutAt: checkOutAt ?? this.checkOutAt,
      method: method ?? this.method,
      autoClosed: autoClosed ?? this.autoClosed,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
