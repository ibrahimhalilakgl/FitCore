// P-2.2 – `gym_applications` koleksiyonunun modeli (docs/04, Bölüm 4.5)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Salon başvurusu ve sonucu.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class GymApplication {
  const GymApplication({
    required this.id,
    required this.applicantId,
    required this.applicantName,
    required this.applicantEmail,
    required this.gymName,
    required this.city,
    required this.address,
    required this.phone,
    required this.status,
    this.description,
    this.rejectionReason,
    this.reviewedBy,
    this.reviewedAt,
    this.gymId,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory GymApplication.fromMap(String id, Map<String, dynamic> data) {
    return GymApplication(
      id: id,
      applicantId: readString(data, 'applicantId'),
      applicantName: readString(data, 'applicantName'),
      applicantEmail: readString(data, 'applicantEmail'),
      gymName: readString(data, 'gymName'),
      city: readString(data, 'city'),
      address: readString(data, 'address'),
      phone: readString(data, 'phone'),
      status: ApplicationStatus.fromValue(readStringOrNull(data, 'status')),
      description: readStringOrNull(data, 'description'),
      rejectionReason: readStringOrNull(data, 'rejectionReason'),
      reviewedBy: readStringOrNull(data, 'reviewedBy'),
      reviewedAt: readDateOrNull(data, 'reviewedAt'),
      gymId: readStringOrNull(data, 'gymId'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; başvuranın `uid`'sidir.
  final String id;

  /// Başvuran kullanıcı.
  final String applicantId;

  /// Başvuranın adı.
  final String applicantName;

  /// Başvuranın e-postası.
  final String applicantEmail;

  /// Salon adı.
  final String gymName;

  /// Şehir.
  final String city;

  /// Adres.
  final String address;

  /// Telefon.
  final String phone;

  /// Salon hakkında açıklama.
  final String? description;

  /// Başvuru durumu.
  final ApplicationStatus status;

  /// Ret nedeni.
  final String? rejectionReason;

  /// Karar veren platform yöneticisi.
  final String? reviewedBy;

  /// Karar zamanı.
  final DateTime? reviewedAt;

  /// Onaylandıysa oluşan salon.
  final String? gymId;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'applicantId': applicantId,
      'applicantName': applicantName,
      'applicantEmail': applicantEmail,
      'gymName': gymName,
      'city': city,
      'address': address,
      'phone': phone,
      if (description != null) 'description': description,
      'status': status.value,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      if (reviewedAt != null) 'reviewedAt': Timestamp.fromDate(reviewedAt!),
      if (gymId != null) 'gymId': gymId,
    };
  }

  GymApplication copyWith({
    String? applicantId,
    String? applicantName,
    String? applicantEmail,
    String? gymName,
    String? city,
    String? address,
    String? phone,
    String? description,
    ApplicationStatus? status,
    String? rejectionReason,
    String? reviewedBy,
    DateTime? reviewedAt,
    String? gymId,
  }) {
    return GymApplication(
      id: id,
      applicantId: applicantId ?? this.applicantId,
      applicantName: applicantName ?? this.applicantName,
      applicantEmail: applicantEmail ?? this.applicantEmail,
      gymName: gymName ?? this.gymName,
      city: city ?? this.city,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      description: description ?? this.description,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      gymId: gymId ?? this.gymId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
