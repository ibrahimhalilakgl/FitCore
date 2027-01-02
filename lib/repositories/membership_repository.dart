// P-6.3 – P-6.5, P-6.7, P-7.4, P-13.1 – `memberships` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/report_limits.dart';
import '../core/constants/collections.dart';
import '../core/constants/notification_texts.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/membership_utils.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/membership.dart';
import '../models/membership_package.dart';
import '../models/payment.dart';
import '../services/firebase_providers.dart';
import 'audit_log_repository.dart';
import 'notification_repository.dart';

/// Üyelik verilirken aynı formda alınan ödeme.
typedef PaymentInput = ({double amount, PaymentMethod method, String? note});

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

  // P-7.4
  /// Bir üyenin bu salondaki üyeliklerini bir kez okur; girişte geçerli üyelik
  /// aranırken kullanılır.
  Future<List<Membership>> fetchMemberMemberships({
    required String gymId,
    required String memberId,
  }) async {
    try {
      return _fromSnapshot(
        await _memberships
            .where('gymId', isEqualTo: gymId)
            .where('memberId', isEqualTo: memberId)
            .get(),
      );
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-6.7
  /// Üyenin kendi üyelik kayıtları (geçmiş dahil), yeniden eskiye. Sorgu
  /// yalnızca üyenin kimliğiyle yapılır; Security Rules ona başkasının
  /// üyeliğini okutmaz.
  Stream<List<Membership>> watchOwnMemberships(String memberId) {
    return _memberships
        .where('memberId', isEqualTo: memberId)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }

  // P-6.4
  static const String overlapMessage =
      'Üyenin bu tarihlerde zaten bir üyeliği var.';
  static const String memberLeftMessage =
      'Bu kullanıcı artık salonunuza bağlı değil.';
  static const String packageNotOnSaleMessage = 'Bu paket artık satışta değil.';

  /// Üyeye üyelik verir ya da üyeliğini yeniler; yeni üyeliğin kimliğini
  /// döndürür. Tek toplu yazmadır: üyelik kaydı (paketin adı, süresi ve fiyatı
  /// kopyalanır), [payment] verildiyse ödeme kaydı, üyeye bildirim ve işlem
  /// kaydı birlikte yazılır; biri reddedilirse hiçbiri yazılmaz.
  ///
  /// [isRenewal] true ise başlangıç tarihi üyenin mevcut üyeliğine göre
  /// belirlenir ve [startDate] dikkate alınmaz.
  // BR-MBR-14
  Future<String> grantMembership({
    required AppUser actor,
    required AppUser member,
    required MembershipPackage package,
    required DateTime startDate,
    required DateTime now,
    bool isRenewal = false,
    PaymentInput? payment,
  }) async {
    final gymId = actor.gymId;
    if (gymId == null || member.gymId != gymId) {
      throw const ValidationFailure(memberLeftMessage);
    }
    // BR-MBR-01: pasif paket yeni satışta kullanılamaz.
    if (!package.isActive || package.gymId != gymId) {
      throw const ValidationFailure(packageNotOnSaleMessage);
    }
    // BR-MBR-15
    if (payment != null && payment.amount <= 0) {
      throw const ValidationFailure(MembershipValidators.paymentAmountMessage);
    }
    try {
      final existing = _fromSnapshot(
        await _memberships
            .where('gymId', isEqualTo: gymId)
            .where('memberId', isEqualTo: member.id)
            .get(),
      );
      final DateTime start;
      if (isRenewal) {
        // BR-MBR-06
        start = MembershipUtils.renewalStartDate(
          MembershipUtils.renewalBase(existing, now),
          now,
        );
      } else {
        start = MembershipUtils.startOfDay(startDate);
        // BR-MBR-04
        if (!MembershipUtils.isAllowedStartDate(start, now)) {
          throw const ValidationFailure(MembershipValidators.startDateMessage);
        }
      }
      // BR-MBR-03
      final end = MembershipUtils.endDateFor(start, package.durationDays);
      // BR-MBR-05
      if (MembershipUtils.overlaps(start, end, existing)) {
        throw const ValidationFailure(overlapMessage);
      }

      final document = _memberships.doc();
      final membership = Membership(
        id: document.id,
        gymId: gymId,
        memberId: member.id,
        memberName: member.fullName,
        packageId: package.id,
        packageName: package.name,
        durationDays: package.durationDays,
        price: package.price,
        startDate: start,
        endDate: end,
        status: MembershipStatus.active,
        frozenDaysUsed: 0,
        createdBy: actor.id,
      );
      final batch = _firestore.batch();
      batch.set(document, {
        ...membership.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (payment != null) {
        final note = payment.note?.trim() ?? '';
        final record = Payment(
          id: '',
          gymId: gymId,
          memberId: member.id,
          memberName: member.fullName,
          membershipId: document.id,
          type: PaymentType.membership,
          amount: payment.amount,
          method: payment.method,
          paidAt: now,
          note: note.isEmpty ? null : note,
          status: PaymentStatus.completed,
          createdBy: actor.id,
        );
        batch.set(_firestore.collection(Collections.payments).doc(), {
          ...record.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      _notifications.addToBatch(
        batch,
        userId: member.id,
        gymId: gymId,
        type: NotificationType.membershipGranted,
        text: NotificationTexts.membershipGranted(package.name, end),
        relatedType: Collections.memberships,
        relatedId: document.id,
        createdBy: actor.id,
      );
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: gymId,
        action: AuditAction.membershipCreated,
        targetType: Collections.memberships,
        targetId: document.id,
        summary: isRenewal
            ? '${member.fullName} üyeliği yenilendi: ${package.name}'
            : '${member.fullName} üyesine üyelik verildi: ${package.name}',
      );
      await batch.commit();
      return document.id;
    } catch (error) {
      throw mapFailure(error);
    }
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

  // P-6.5
  static const String noFreezeRightMessage =
      'Bu üyeliğin dondurma hakkı kalmadı.';
  static const String onlyValidCanFreezeMessage =
      'Yalnızca geçerli üyelikler dondurulabilir.';
  static const String onlyFrozenCanResumeMessage =
      'Yalnızca dondurulmuş üyelikler devam ettirilebilir.';
  static const String alreadyEndedMessage = 'Bu üyelik zaten sona ermiş.';
  static const String reminderNotDueMessage =
      'Hatırlatma yalnızca bitişine 7 gün ya da az kalan üyelik için '
      'gönderilebilir.';
  static const String reminderTooSoonMessage =
      'Bu üyeye son 24 saat içinde hatırlatma gönderildi.';

  /// Üyeliğin güncel kaydını okur. İşlemler ekrandaki kopyaya değil bu kayda
  /// göre karar verir; böylece aynı anda başka bir cihazdan yapılan değişiklik
  /// gözden kaçmaz.
  Future<Membership> _current(String membershipId) async {
    final snapshot = await _memberships.doc(membershipId).get();
    final data = snapshot.data();
    if (data == null) throw const NotFoundFailure();
    return Membership.fromMap(snapshot.id, data);
  }

  /// Üyeliği dondurur. Yalnızca geçerli üyelik dondurulabilir ve kalan
  /// dondurma hakkı sıfırdan büyük olmalıdır. Üyeye bildirim ve işlem kaydı
  /// aynı toplu yazmadadır.
  // BR-MBR-09, BR-MBR-20
  Future<void> freeze({
    required AppUser actor,
    required String membershipId,
    required int freezeMaxDays,
    required DateTime now,
  }) async {
    try {
      final membership = await _current(membershipId);
      if (!MembershipUtils.isCurrentlyValid(membership, now)) {
        throw const ValidationFailure(onlyValidCanFreezeMessage);
      }
      if (MembershipUtils.remainingFreezeDays(membership, freezeMaxDays) == 0) {
        throw const ValidationFailure(noFreezeRightMessage);
      }
      final batch = _firestore.batch();
      batch.update(_memberships.doc(membership.id), {
        'status': MembershipStatus.frozen.value,
        'freezeStartDate': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _notifications.addToBatch(
        batch,
        userId: membership.memberId,
        gymId: membership.gymId,
        type: NotificationType.membershipFrozen,
        text: NotificationTexts.membershipFrozen(),
        relatedType: Collections.memberships,
        relatedId: membership.id,
        createdBy: actor.id,
      );
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: membership.gymId,
        action: AuditAction.membershipFrozen,
        targetType: Collections.memberships,
        targetId: membership.id,
        summary: '${membership.memberName} üyeliği donduruldu',
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Dondurulmuş üyeliği devam ettirir: bitiş, dondurulan gün kadar ileri
  /// alınır.
  // BR-MBR-10, BR-MBR-20
  Future<void> resume({
    required AppUser actor,
    required String membershipId,
    required int freezeMaxDays,
    required DateTime now,
  }) async {
    try {
      final membership = await _current(membershipId);
      if (membership.status != MembershipStatus.frozen) {
        throw const ValidationFailure(onlyFrozenCanResumeMessage);
      }
      final batch = _firestore.batch();
      _addResumeToBatch(
        batch,
        actor: actor,
        membership: membership,
        result: MembershipUtils.resumeResult(membership, now, freezeMaxDays),
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Üyeliği iptal eder. Neden zorunludur; iptal geri alınamaz ve ödeme
  /// kaydını değiştirmez.
  // BR-MBR-12, BR-MBR-20
  Future<void> cancel({
    required AppUser actor,
    required String membershipId,
    required String reason,
    required DateTime now,
  }) async {
    final text = reason.trim();
    final reasonError = MembershipValidators.cancelReason(text);
    if (reasonError != null) throw ValidationFailure(reasonError);
    try {
      final membership = await _current(membershipId);
      if (membership.status != MembershipStatus.active &&
          membership.status != MembershipStatus.frozen) {
        throw const ValidationFailure(alreadyEndedMessage);
      }
      final batch = _firestore.batch();
      batch.update(_memberships.doc(membership.id), {
        'status': MembershipStatus.cancelled.value,
        'cancelReason': text,
        'cancelledAt': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _notifications.addToBatch(
        batch,
        userId: membership.memberId,
        gymId: membership.gymId,
        type: NotificationType.membershipCancelled,
        text: NotificationTexts.membershipCancelled(text),
        relatedType: Collections.memberships,
        relatedId: membership.id,
        createdBy: actor.id,
      );
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: membership.gymId,
        action: AuditAction.membershipCancelled,
        targetType: Collections.memberships,
        targetId: membership.id,
        summary: '${membership.memberName} üyeliği iptal edildi',
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Üyeye üyeliğinin bitmek üzere olduğunu hatırlatır. Yalnızca bitişine 7
  /// gün ya da az kalan geçerli üyelik için ve aynı üyeliğe 24 saatte bir kez
  /// gönderilir. Bildirim ile `lastReminderAt` güncellemesi tek toplu
  /// yazmadır.
  // BR-MBR-17
  Future<void> sendReminder({
    required AppUser actor,
    required String membershipId,
    required DateTime now,
  }) async {
    try {
      final membership = await _current(membershipId);
      if (!MembershipUtils.isExpiringSoon(membership, now)) {
        throw const ValidationFailure(reminderNotDueMessage);
      }
      final last = membership.lastReminderAt;
      if (last != null &&
          now.difference(last) < MembershipUtils.reminderInterval) {
        throw const ValidationFailure(reminderTooSoonMessage);
      }
      final days = MembershipUtils.remainingDays(membership, now);
      final batch = _firestore.batch();
      batch.update(_memberships.doc(membership.id), {
        'lastReminderAt': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _notifications.addToBatch(
        batch,
        userId: membership.memberId,
        gymId: membership.gymId,
        type: NotificationType.membershipExpiring,
        text: NotificationTexts.membershipExpiring(days),
        relatedType: Collections.memberships,
        relatedId: membership.id,
        createdBy: actor.id,
      );
      await batch.commit();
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
      text: NotificationTexts.membershipResumed(result.newEndDate),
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

  // P-13.1
  /// Salonda [from] (dahil) ile [to] (hariç) arasında verilen üyelikler,
  /// yeniden eskiye; "Yeni üyelikler" ve "Pakete göre satış" raporlarında
  /// kullanılır.
  // BR-DSH-07
  Future<List<Membership>> fetchCreatedBetween({
    required String gymId,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final snapshot = await _memberships
          .where('gymId', isEqualTo: gymId)
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
          .where('createdAt', isLessThan: Timestamp.fromDate(to))
          .orderBy('createdAt', descending: true)
          .limit(ReportLimits.queryLimit)
          .get();
      return ReportLimits.ensureWithin(_fromSnapshot(snapshot));
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
