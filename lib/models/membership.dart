// P-2.3 – `memberships` koleksiyonunun modeli (docs/04, Bölüm 4.7)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Üyeye verilen üyelik.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class Membership {
  const Membership({
    required this.id,
    required this.gymId,
    required this.memberId,
    required this.memberName,
    required this.packageId,
    required this.packageName,
    required this.durationDays,
    required this.price,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.frozenDaysUsed,
    required this.createdBy,
    this.freezeStartDate,
    this.cancelReason,
    this.cancelledAt,
    this.lastReminderAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory Membership.fromMap(String id, Map<String, dynamic> data) {
    return Membership(
      id: id,
      gymId: readString(data, 'gymId'),
      memberId: readString(data, 'memberId'),
      memberName: readString(data, 'memberName'),
      packageId: readString(data, 'packageId'),
      packageName: readString(data, 'packageName'),
      durationDays: readInt(data, 'durationDays'),
      price: readDouble(data, 'price'),
      startDate: readDate(data, 'startDate'),
      endDate: readDate(data, 'endDate'),
      status: MembershipStatus.fromValue(readStringOrNull(data, 'status')),
      frozenDaysUsed: readInt(data, 'frozenDaysUsed'),
      createdBy: readString(data, 'createdBy'),
      freezeStartDate: readDateOrNull(data, 'freezeStartDate'),
      cancelReason: readStringOrNull(data, 'cancelReason'),
      cancelledAt: readDateOrNull(data, 'cancelledAt'),
      lastReminderAt: readDateOrNull(data, 'lastReminderAt'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon.
  final String gymId;

  /// Üye.
  final String memberId;

  /// Üyenin adı (kopya).
  final String memberName;

  /// Satılan paket.
  final String packageId;

  /// Paket adı (kopya).
  final String packageName;

  /// Satış anındaki süre (kopya).
  final int durationDays;

  /// Satış anındaki fiyat (kopya).
  final double price;

  /// Başlangıç günü.
  final DateTime startDate;

  /// Bitiş günü; dondurma bitince ileri alınır.
  final DateTime endDate;

  /// Üyelik durumu.
  final MembershipStatus status;

  /// Dondurulmuşsa dondurma başlangıcı.
  final DateTime? freezeStartDate;

  /// Bu üyelikte kullanılan toplam dondurma günü.
  final int frozenDaysUsed;

  /// İptal nedeni.
  final String? cancelReason;

  /// İptal zamanı.
  final DateTime? cancelledAt;

  /// Üyeye son hatırlatma bildiriminin gönderildiği zaman.
  final DateTime? lastReminderAt;

  /// Üyeliği veren salon yöneticisi.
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
      'packageId': packageId,
      'packageName': packageName,
      'durationDays': durationDays,
      'price': price,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'status': status.value,
      if (freezeStartDate != null)
        'freezeStartDate': Timestamp.fromDate(freezeStartDate!),
      'frozenDaysUsed': frozenDaysUsed,
      if (cancelReason != null) 'cancelReason': cancelReason,
      if (cancelledAt != null) 'cancelledAt': Timestamp.fromDate(cancelledAt!),
      if (lastReminderAt != null)
        'lastReminderAt': Timestamp.fromDate(lastReminderAt!),
      'createdBy': createdBy,
    };
  }

  Membership copyWith({
    String? gymId,
    String? memberId,
    String? memberName,
    String? packageId,
    String? packageName,
    int? durationDays,
    double? price,
    DateTime? startDate,
    DateTime? endDate,
    MembershipStatus? status,
    DateTime? freezeStartDate,
    int? frozenDaysUsed,
    String? cancelReason,
    DateTime? cancelledAt,
    DateTime? lastReminderAt,
    String? createdBy,
  }) {
    return Membership(
      id: id,
      gymId: gymId ?? this.gymId,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      packageId: packageId ?? this.packageId,
      packageName: packageName ?? this.packageName,
      durationDays: durationDays ?? this.durationDays,
      price: price ?? this.price,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      freezeStartDate: freezeStartDate ?? this.freezeStartDate,
      frozenDaysUsed: frozenDaysUsed ?? this.frozenDaysUsed,
      cancelReason: cancelReason ?? this.cancelReason,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      lastReminderAt: lastReminderAt ?? this.lastReminderAt,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
