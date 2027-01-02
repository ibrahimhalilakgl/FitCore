// P-2.6, P-12.1, P-12.2 – `notifications` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/constants/notification_texts.dart';
import '../core/errors/failure_mapper.dart';
import '../models/app_notification.dart';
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
    // P-12.1: başlık ve metin `NotificationTexts` şablonlarından gelir.
    required NotificationText text,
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
      'title': text.title,
      'body': text.body,
      'relatedType': ?relatedType,
      'relatedId': ?relatedId,
      'isRead': false,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // P-12.2
  /// Bir toplu yazmaya konan en fazla işlem sayısı (Firestore sınırı 500).
  static const int maxBatchWrites = 450;

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection(Collections.notifications);

  /// Kullanıcının okunmamış bildirimleri. Sorgu alıcının kimliğini içerir;
  /// Security Rules yalnızca alıcıya okutur.
  Query<Map<String, dynamic>> _unreadOf(String userId) => _notifications
      .where('userId', isEqualTo: userId)
      .where('isRead', isEqualTo: false);

  // P-12.2
  /// Kullanıcının bildirimleri, yeniden eskiye; en fazla [limit] kayıt. Ekran
  /// "daha fazla" istendikçe sayıyı büyütür.
  Stream<List<AppNotification>> watchNotifications({
    required String userId,
    required int limit,
  }) {
    return _notifications
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              AppNotification.fromMap(doc.id, doc.data()),
          ],
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  // P-12.2
  /// Okunmamış bildirim sayısı; canlı dinlenir, yeni bildirim geldiğinde
  /// yenileme gerektirmeden değişir.
  // BR-NTF-06
  Stream<int> watchUnreadCount(String userId) {
    return _unreadOf(userId)
        .snapshots()
        .map((snapshot) => snapshot.size)
        .handleError((Object error) => throw mapFailure(error));
  }

  // P-12.2
  /// Bildirimi okundu yapar. Alıcı bildirimde yalnızca bu alanı
  /// değiştirebilir; istek başka alan içermez.
  // BR-NTF-04
  Future<void> markRead(String notificationId) async {
    try {
      await _notifications.doc(notificationId).update({'isRead': true});
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-12.2
  /// Kullanıcının okunmamış bildirimlerinin hepsini tek toplu yazmada okundu
  /// yapar; güncellenen bildirim sayısını döndürür. Okunmamış sayısı
  /// [maxBatchWrites] değerini aşarsa o büyüklükte toplu yazmalara bölünür.
  // BR-NTF-05
  Future<int> markAllRead(String userId) async {
    try {
      final unread = (await _unreadOf(userId).get()).docs;
      for (var start = 0; start < unread.length; start += maxBatchWrites) {
        final batch = _firestore.batch();
        for (final doc in unread.skip(start).take(maxBatchWrites)) {
          batch.update(doc.reference, {'isRead': true}); // BR-NTF-04
        }
        await batch.commit();
      }
      return unread.length;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-12.2
  /// Bildirimi siler; yalnızca alıcı silebilir (Security Rules).
  Future<void> delete(String notificationId) async {
    try {
      await _notifications.doc(notificationId).delete();
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
