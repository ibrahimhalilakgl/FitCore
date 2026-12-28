// P-2.3 – `payments` koleksiyonunun modeli (docs/04, Bölüm 4.8)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Ödeme kayıtları.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class Payment {
  const Payment({
    required this.id,
    required this.gymId,
    required this.memberId,
    required this.memberName,
    required this.type,
    required this.amount,
    required this.method,
    required this.paidAt,
    required this.status,
    required this.createdBy,
    this.membershipId,
    this.note,
    this.voidReason,
    this.voidedAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory Payment.fromMap(String id, Map<String, dynamic> data) {
    return Payment(
      id: id,
      gymId: readString(data, 'gymId'),
      memberId: readString(data, 'memberId'),
      memberName: readString(data, 'memberName'),
      type: PaymentType.fromValue(readStringOrNull(data, 'type')),
      amount: readDouble(data, 'amount'),
      method: PaymentMethod.fromValue(readStringOrNull(data, 'method')),
      paidAt: readDate(data, 'paidAt'),
      status: PaymentStatus.fromValue(readStringOrNull(data, 'status')),
      createdBy: readString(data, 'createdBy'),
      membershipId: readStringOrNull(data, 'membershipId'),
      note: readStringOrNull(data, 'note'),
      voidReason: readStringOrNull(data, 'voidReason'),
      voidedAt: readDateOrNull(data, 'voidedAt'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon.
  final String gymId;

  /// Ödeyen üye.
  final String memberId;

  /// Üyenin adı (kopya).
  final String memberName;

  /// Üyelik ödemesiyse ilgili üyelik.
  final String? membershipId;

  /// Ödeme türü.
  final PaymentType type;

  /// Tutar; sıfırdan büyük.
  final double amount;

  /// Ödeme yöntemi.
  final PaymentMethod method;

  /// Ödeme zamanı.
  final DateTime paidAt;

  /// Not.
  final String? note;

  /// Ödeme durumu.
  final PaymentStatus status;

  /// İptal nedeni.
  final String? voidReason;

  /// İptal zamanı.
  final DateTime? voidedAt;

  /// Kaydı giren salon yöneticisi.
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
      'memberId': memberId,
      'memberName': memberName,
      if (membershipId != null) 'membershipId': membershipId,
      'type': type.value,
      'amount': amount,
      'method': method.value,
      'paidAt': Timestamp.fromDate(paidAt),
      if (note != null) 'note': note,
      'status': status.value,
      if (voidReason != null) 'voidReason': voidReason,
      if (voidedAt != null) 'voidedAt': Timestamp.fromDate(voidedAt!),
      'createdBy': createdBy,
    };
  }

  Payment copyWith({
    String? gymId,
    String? memberId,
    String? memberName,
    String? membershipId,
    PaymentType? type,
    double? amount,
    PaymentMethod? method,
    DateTime? paidAt,
    String? note,
    PaymentStatus? status,
    String? voidReason,
    DateTime? voidedAt,
    String? createdBy,
  }) {
    return Payment(
      id: id,
      gymId: gymId ?? this.gymId,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      membershipId: membershipId ?? this.membershipId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      method: method ?? this.method,
      paidAt: paidAt ?? this.paidAt,
      note: note ?? this.note,
      status: status ?? this.status,
      voidReason: voidReason ?? this.voidReason,
      voidedAt: voidedAt ?? this.voidedAt,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
