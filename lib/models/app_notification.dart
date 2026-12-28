// P-2.5 – `notifications` koleksiyonunun modeli (docs/04, Bölüm 4.23)
import 'enums.dart';
import 'map_readers.dart';

/// Kullanıcıya özel bildirimler.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdBy,
    this.gymId,
    this.relatedType,
    this.relatedId,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    return AppNotification(
      id: id,
      userId: readString(data, 'userId'),
      type: NotificationType.fromValue(readStringOrNull(data, 'type')),
      title: readString(data, 'title'),
      body: readString(data, 'body'),
      isRead: readBool(data, 'isRead'),
      createdBy: readString(data, 'createdBy'),
      gymId: readStringOrNull(data, 'gymId'),
      relatedType: readStringOrNull(data, 'relatedType'),
      relatedId: readStringOrNull(data, 'relatedId'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// Alıcı.
  final String userId;

  /// İlgili salon.
  final String? gymId;

  /// Bildirim türü.
  final NotificationType type;

  /// Başlık.
  final String title;

  /// Metin.
  final String body;

  /// İlgili kaydın koleksiyonu.
  final String? relatedType;

  /// İlgili kaydın kimliği.
  final String? relatedId;

  /// Okundu mu.
  final bool isRead;

  /// Bildirimi oluşturan kullanıcı.
  final String createdBy;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      if (gymId != null) 'gymId': gymId,
      'type': type.value,
      'title': title,
      'body': body,
      if (relatedType != null) 'relatedType': relatedType,
      if (relatedId != null) 'relatedId': relatedId,
      'isRead': isRead,
      'createdBy': createdBy,
    };
  }

  AppNotification copyWith({
    String? userId,
    String? gymId,
    NotificationType? type,
    String? title,
    String? body,
    String? relatedType,
    String? relatedId,
    bool? isRead,
    String? createdBy,
  }) {
    return AppNotification(
      id: id,
      userId: userId ?? this.userId,
      gymId: gymId ?? this.gymId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      relatedType: relatedType ?? this.relatedType,
      relatedId: relatedId ?? this.relatedId,
      isRead: isRead ?? this.isRead,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
