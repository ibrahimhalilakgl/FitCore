// P-2.2 – `audit_logs` koleksiyonunun modeli (docs/04, Bölüm 4.3)
import 'enums.dart';
import 'map_readers.dart';

/// Kritik işlemlerin kaydı.
///
/// Değişmez (immutable) bir sınıftır: alanlar sonradan değiştirilemez, değişiklik
/// [copyWith] ile yeni bir kopya üretilerek yapılır.
class AuditLog {
  const AuditLog({
    required this.id,
    required this.actorId,
    required this.actorName,
    required this.actorRole,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.summary,
    this.gymId,
    this.createdAt,
    this.updatedAt,
  });

  /// Firestore kaydından model üretir. Eksik ya da beklenmeyen türde alan
  /// hata fırlatmaz; varsayılan değere düşer.
  factory AuditLog.fromMap(String id, Map<String, dynamic> data) {
    return AuditLog(
      id: id,
      actorId: readString(data, 'actorId'),
      actorName: readString(data, 'actorName'),
      actorRole: UserRole.fromValue(readStringOrNull(data, 'actorRole')),
      action: AuditAction.fromValue(readStringOrNull(data, 'action')),
      targetType: readString(data, 'targetType'),
      targetId: readString(data, 'targetId'),
      summary: readString(data, 'summary'),
      gymId: readStringOrNull(data, 'gymId'),
      createdAt: readDateOrNull(data, 'createdAt'),
      updatedAt: readDateOrNull(data, 'updatedAt'),
    );
  }

  /// Kayıt kimliği; Firestore üretir.
  final String id;

  /// İşlemi yapan kullanıcı.
  final String actorId;

  /// İşlemi yapanın adı.
  final String actorName;

  /// İşlem anındaki rolü.
  final UserRole actorRole;

  /// İşlem bir salona aitse salon.
  final String? gymId;

  /// İşlem türü.
  final AuditAction action;

  /// Etkilenen kaydın koleksiyonu.
  final String targetType;

  /// Etkilenen kaydın kimliği.
  final String targetId;

  /// Okunabilir özet: "Ayşe Kaya antrenör yapıldı".
  final String summary;

  /// Kaydın oluşturulma ve son güncellenme zamanı; sunucu saatiyle yazılır.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Firestore'a yazılacak alanlar. `id`, `createdAt` ve `updatedAt` yer almaz:
  /// kimlik kaydın yoludur, zaman damgalarını repository sunucu saatiyle yazar.
  /// Değeri null olan isteğe bağlı alanlar yazılmaz.
  Map<String, dynamic> toMap() {
    return {
      'actorId': actorId,
      'actorName': actorName,
      'actorRole': actorRole.value,
      if (gymId != null) 'gymId': gymId,
      'action': action.value,
      'targetType': targetType,
      'targetId': targetId,
      'summary': summary,
    };
  }

  AuditLog copyWith({
    String? actorId,
    String? actorName,
    UserRole? actorRole,
    String? gymId,
    AuditAction? action,
    String? targetType,
    String? targetId,
    String? summary,
  }) {
    return AuditLog(
      id: id,
      actorId: actorId ?? this.actorId,
      actorName: actorName ?? this.actorName,
      actorRole: actorRole ?? this.actorRole,
      gymId: gymId ?? this.gymId,
      action: action ?? this.action,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      summary: summary ?? this.summary,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
