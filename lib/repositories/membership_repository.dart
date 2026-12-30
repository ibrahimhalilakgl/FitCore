// P-6.3 – `memberships` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/membership_utils.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/membership.dart';
import '../services/firebase_providers.dart';
import 'audit_log_repository.dart';
import 'notification_repository.dart';

final membershipRepositoryProvider = Provider<MembershipRepository>(
  (ref) => MembershipRepository(
    ref.watch(firestoreProvider),
    notifications: ref.watch(notificationRepositoryProvider),
    auditLogs: ref.watch(auditLogRepositoryProvider),
  ),
);

class MembershipRepository {
  MembershipRepository(
    this._firestore, {
    NotificationRepository? notifications,
    AuditLogRepository? auditLogs,
  }) : _notifications = notifications ?? NotificationRepository(_firestore),
       _auditLogs = auditLogs ?? AuditLogRepository(_firestore);

  /// Bir toplu yazmaya konan en fazla işlem sayısı. Firestore bir toplu
  /// yazmada en fazla 500 işleme izin verir; sınırın altında kalınır.
  static const int maxBatchWrites = 450;

  final FirebaseFirestore _firestore;
  final NotificationRepository _notifications;
  final AuditLogRepository _auditLogs;

  CollectionReference<Map<String, dynamic>> get _memberships =>
      _firestore.collection(Collections.memberships);

  static List<Membership> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs) Membership.fromMap(doc.id, doc.data()),
  ];

  /// Salonun `active`, `frozen` ve `expired` üyeliklerini canlı dinler. Üyeler
  /// listesindeki durum etiketi bu kayıtlarla belirlenir.
  Stream<List<Membership>> watchGymMemberships(String gymId) {
    return _memberships
        .where('gymId', isEqualTo: gymId)
        .where(
          'status',
          whereIn: [
            MembershipStatus.active.value,
            MembershipStatus.frozen.value,
            MembershipStatus.expired.value,
          ],
        )
        .orderBy('endDate')
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Bir üyenin bu salondaki bütün üyelik kayıtları (geçmiş dahil), yeniden
  /// eskiye. Salon yöneticisinin sorgusu salonla sınırlanır; Security Rules
  /// başka salonun kaydını okutmaz.
  Stream<List<Membership>> watchMemberHistory({
    required String gymId,
    required String memberId,
  }) {
    return _memberships
        .where('gymId', isEqualTo: gymId)
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map(
          (snapshot) =>
              _fromSnapshot(snapshot)
                ..sort((a, b) => b.startDate.compareTo(a.startDate)),
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Durumu `active` olup bitişi geçmiş üyelikleri `expired` yapar; kaç
  /// üyeliğin güncellendiğini döndürür. Güncellemeler, bir toplu yazmanın
  /// kayıt sınırını aşmayacak biçimde parçalara bölünür.
  // BR-MBR-13
  Future<int> expireEnded({
    required String gymId,
    required DateTime now,
  }) async {
    try {
      final snapshot = await _memberships
          .where('gymId', isEqualTo: gymId)
          .where('status', isEqualTo: MembershipStatus.active.value)
          .where('endDate', isLessThan: Timestamp.fromDate(now))
          .get();
      final docs = snapshot.docs;
      for (var start = 0; start < docs.length; start += maxBatchWrites) {
        final batch = _firestore.batch();
        for (final doc in docs.skip(start).take(maxBatchWrites)) {
          batch.update(doc.reference, {
            'status': MembershipStatus.expired.value,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
      }
      return docs.length;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Dondurma hakkı dolmuş dondurulmuş üyelikleri devam ettirir; kaç üyeliğin
  /// devam ettirildiğini döndürür. Her üyelik üç kayıt yazar (üyelik, bildirim,
  /// işlem kaydı); parçalar buna göre bölünür.
  // BR-MBR-11
  Future<int> resumeExhausted({
    required AppUser actor,
    required String gymId,
    required int freezeMaxDays,
    required DateTime now,
  }) async {
    try {
      final snapshot = await _memberships
          .where('gymId', isEqualTo: gymId)
          .where('status', isEqualTo: MembershipStatus.frozen.value)
          .get();
      final exhausted = [
        for (final membership in _fromSnapshot(snapshot))
          if (MembershipUtils.isFreezeExhausted(membership, now, freezeMaxDays))
            membership,
      ];
      const perBatch = maxBatchWrites ~/ 3;
      for (var start = 0; start < exhausted.length; start += perBatch) {
        final batch = _firestore.batch();
        for (final membership in exhausted.skip(start).take(perBatch)) {
          _addResumeToBatch(
            batch,
            actor: actor,
            membership: membership,
            result: MembershipUtils.resumeResult(
              membership,
              now,
              freezeMaxDays,
            ),
          );
        }
        await batch.commit();
      }
      return exhausted.length;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Devam ettirmenin üç kaydını [batch] toplu yazmasına ekler: üyelik
  /// yeniden `active` olur ve bitişi ileri alınır; üyeye bildirim gider; işlem
  /// kaydı yazılır.
  // BR-MBR-10, BR-MBR-20
  void _addResumeToBatch(
    WriteBatch batch, {
    required AppUser actor,
    required Membership membership,
    required ResumeResult result,
  }) {
    batch.update(_memberships.doc(membership.id), {
      'status': MembershipStatus.active.value,
      'endDate': Timestamp.fromDate(result.newEndDate),
      'frozenDaysUsed': result.newFrozenDaysUsed,
      'freezeStartDate': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _notifications.addToBatch(
      batch,
      userId: membership.memberId,
      gymId: membership.gymId,
      type: NotificationType.membershipGranted,
      title: 'Üyeliğiniz yeniden başladı',
      body: 'Yeni bitiş tarihiniz: ${AppDateUtils.date(result.newEndDate)}.',
      relatedType: Collections.memberships,
      relatedId: membership.id,
      createdBy: actor.id,
    );
    _auditLogs.addToBatch(
      batch,
      actor: actor,
      gymId: membership.gymId,
      action: AuditAction.membershipResumed,
      targetType: Collections.memberships,
      targetId: membership.id,
      summary: '${membership.memberName} üyeliği yeniden başlatıldı',
    );
  }
}
