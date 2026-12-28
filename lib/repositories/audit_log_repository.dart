// P-2.6 – İşlem kaydını toplu yazmaya ekleyen yardımcı
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../services/firebase_providers.dart';

final auditLogRepositoryProvider = Provider<AuditLogRepository>(
  (ref) => AuditLogRepository(ref.watch(firestoreProvider)),
);

class AuditLogRepository {
  AuditLogRepository(this._firestore);

  final FirebaseFirestore _firestore;

  /// [batch] toplu yazmasına tek bir işlem kaydı ekler; kendi başına yazma
  /// yapmaz. Kayıt, asıl işlemle aynı toplu yazmada oluşur; biri reddedilirse
  /// hiçbiri yazılmaz. [actor] işlemi yapan kullanıcıdır; Security Rules
  /// `actorId` ve `actorRole` alanlarının gerçekten ona ait olmasını zorunlu
  /// tutar.
  // BR-USR-09
  void addToBatch(
    WriteBatch batch, {
    required AppUser actor,
    required AuditAction action,
    required String targetType,
    required String targetId,
    required String summary,
    String? gymId,
  }) {
    final document = _firestore.collection(Collections.auditLogs).doc();
    batch.set(document, {
      'actorId': actor.id,
      'actorName': actor.fullName,
      'actorRole': actor.role.value,
      'gymId': ?gymId,
      'action': action.value,
      'targetType': targetType,
      'targetId': targetId,
      'summary': summary,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
