// P-2.5 – `announcements` koleksiyonunun modeli (docs/04, Bölüm 4.24)
import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'map_readers.dart';

/// Salon ve sistem duyuruları.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class Announcement {
  const Announcement({
    required this.id,
    required this.gymId,
    required this.title,
    required this.body,
    required this.audience,
    required this.isPinned,
    required this.publishedAt,
    required this.createdBy,
    required this.createdByName,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory Announcement.fromMap(String id, Map<String, dynamic> data) {
    return Announcement(
      id: id,
      gymId: readString(data, 'gymId'),
      title: readString(data, 'title'),
      body: readString(data, 'body'),
      audience: Audience.fromValue(readStringOrNull(data, 'audience')),
      isPinned: readBool(data, 'isPinned'),
      publishedAt: readDate(data, 'publishedAt'),
      createdBy: readString(data, 'createdBy'),
      createdByName: readString(data, 'createdByName'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Salon kimliği ya da `"global"`.
  final String gymId;

  /// Başlık.
  final String title;

  /// Metin.
  final String body;

  /// Hedef kitle.
  final Audience audience;

  /// Sabitlenmiş mi.
  final bool isPinned;

  /// Yayın zamanı.
  final DateTime publishedAt;

  /// Yayınlayan kullanıcı.
  final String createdBy;

  /// Yayınlayanın adı (kopya).
  final String createdByName;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'gymId': gymId,
      'title': title,
      'body': body,
      'audience': audience.value,
      'isPinned': isPinned,
      'publishedAt': Timestamp.fromDate(publishedAt),
      'createdBy': createdBy,
      'createdByName': createdByName,
    };
  }

  Announcement copyWith({
    String? gymId,
    String? title,
    String? body,
    Audience? audience,
    bool? isPinned,
    DateTime? publishedAt,
    String? createdBy,
    String? createdByName,
  }) {
    return Announcement(
      id: id,
      gymId: gymId ?? this.gymId,
      title: title ?? this.title,
      body: body ?? this.body,
      audience: audience ?? this.audience,
      isPinned: isPinned ?? this.isPinned,
      publishedAt: publishedAt ?? this.publishedAt,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
