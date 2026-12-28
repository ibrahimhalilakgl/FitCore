// P-2.6 – Bildirim kaydını toplu yazmaya ekleyen yardımcı
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../models/enums.dart';
import '../services/firebase_providers.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(firestoreProvider)),
);

class NotificationRepository {
  NotificationRepository(this._firestore);

  final FirebaseFirestore _firestore;

  /// [batch] toplu yazmasına tek bir bildirim kaydı ekler; kendi başına yazma
  /// yapmaz. Bildirim, onu doğuran işlemle aynı toplu yazmada oluşur; işlem
  /// başarısız olursa bildirim de oluşmaz.
  // BR-NTF-01
  void addToBatch(
    WriteBatch batch, {
    required String userId,
    required NotificationType type,
    required String title,
    required String body,
    required String createdBy,
    String? gymId,
    String? relatedType,
    String? relatedId,
  }) {
    final document = _firestore.collection(Collections.notifications).doc();
    batch.set(document, {
      'userId': userId,
      'gymId': ?gymId,
      'type': type.value,
      'title': title,
      'body': body,
      'relatedType': ?relatedType,
      'relatedId': ?relatedId,
      'isRead': false,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
