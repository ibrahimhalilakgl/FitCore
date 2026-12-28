// P-2.2 – `users` koleksiyonunun modeli (docs/04, Bölüm 4.1)
import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/formatters.dart';
import 'enums.dart';
import 'map_readers.dart';

/// Kullanıcı profili, rolü, bağlı olduğu salon.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.fullNameLower,
    required this.role,
    required this.isActive,
    this.phone,
    this.birthDate,
    this.gender,
    this.heightCm,
    this.gymId,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory AppUser.fromMap(String id, Map<String, dynamic> data) {
    return AppUser(
      id: id,
      email: readString(data, 'email'),
      fullName: readString(data, 'fullName'),
      fullNameLower: readString(data, 'fullNameLower'),
      role: UserRole.fromValue(readStringOrNull(data, 'role')),
      isActive: readBool(data, 'isActive'),
      phone: readStringOrNull(data, 'phone'),
      birthDate: readDateOrNull(data, 'birthDate'),
      gender: data['gender'] == null
          ? null
          : Gender.fromValue(readStringOrNull(data, 'gender')),
      heightCm: readDoubleOrNull(data, 'heightCm'),
      gymId: readStringOrNull(data, 'gymId'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Authentication `uid`'sine eşittir.
  final String id;

  /// Giriş e-postası.
  final String email;

  /// Ad soyad.
  final String fullName;

  /// Arama için küçük harfli ad.
  final String fullNameLower;

  /// Telefon.
  final String? phone;

  /// Doğum tarihi.
  final DateTime? birthDate;

  /// Cinsiyet.
  final Gender? gender;

  /// Boy.
  final double? heightCm;

  /// `roles` kaydının kimliği.
  final UserRole role;

  /// Bağlı olduğu salon; salonsuz kullanıcıda `null`.
  final String? gymId;

  /// `false` ise hesap pasiftir.
  final bool isActive;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Ad ve soyadın baş harfleri; avatar için ("ibrahim halil akgül" → "İA").
  String get initials => Formatters.initials(fullName);

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'fullName': fullName,
      'fullNameLower': fullNameLower,
      if (phone != null) 'phone': phone,
      if (birthDate != null) 'birthDate': Timestamp.fromDate(birthDate!),
      if (gender != null) 'gender': gender!.value,
      if (heightCm != null) 'heightCm': heightCm,
      'role': role.value,
      if (gymId != null) 'gymId': gymId,
      'isActive': isActive,
    };
  }

  AppUser copyWith({
    String? email,
    String? fullName,
    String? fullNameLower,
    String? phone,
    DateTime? birthDate,
    Gender? gender,
    double? heightCm,
    UserRole? role,
    String? gymId,
    bool? isActive,
  }) {
    return AppUser(
      id: id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      fullNameLower: fullNameLower ?? this.fullNameLower,
      phone: phone ?? this.phone,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      heightCm: heightCm ?? this.heightCm,
      role: role ?? this.role,
      gymId: gymId ?? this.gymId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
