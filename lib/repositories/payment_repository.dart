// P-6.6, P-13.1 – `payments` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/report_limits.dart';
import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../core/utils/membership_utils.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/payment.dart';
import '../services/firebase_providers.dart';
import 'audit_log_repository.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(
    ref.watch(firestoreProvider),
    auditLogs: ref.watch(auditLogRepositoryProvider),
  ),
);

class PaymentRepository {
  PaymentRepository(this._firestore, {AuditLogRepository? auditLogs})
    : _auditLogs = auditLogs ?? AuditLogRepository(_firestore);

  static const String alreadyVoidedMessage = 'Bu ödeme zaten iptal edilmiş.';
  static const String memberLeftMessage =
      'Bu kullanıcı artık salonunuza bağlı değil.';

  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogs;

  CollectionReference<Map<String, dynamic>> get _payments =>
      _firestore.collection(Collections.payments);

  static List<Payment> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [for (final doc in snapshot.docs) Payment.fromMap(doc.id, doc.data())];

  /// Bir üyenin ödemeleri, yeniden eskiye.
  ///
  /// Salon yöneticisi [gymId] vererek çağırır: sorgu salonla sınırlanır ve
  /// sıralama istemcide yapılır. Üye kendi ödemeleri için [gymId] vermez;
  /// Security Rules ona yalnızca kendi kayıtlarını okutur.
  Stream<List<Payment>> watchMemberPayments({
    required String memberId,
    String? gymId,
  }) {
    final Stream<List<Payment>> stream;
    if (gymId == null) {
      stream = _payments
          .where('memberId', isEqualTo: memberId)
          .orderBy('paidAt', descending: true)
          .snapshots()
          .map(_fromSnapshot);
    } else {
      stream = _payments
          .where('gymId', isEqualTo: gymId)
          .where('memberId', isEqualTo: memberId)
          .snapshots()
          .map(
            (snapshot) =>
                _fromSnapshot(snapshot)
                  ..sort((a, b) => b.paidAt.compareTo(a.paidAt)),
          );
    }
    return stream.handleError((Object error) => throw mapFailure(error));
  }

  /// Salonun [from] (dahil) ile [to] (hariç) arasındaki ödemeleri, yeniden
  /// eskiye; gelir raporunda kullanılır.
  Future<List<Payment>> fetchGymPayments({
    required String gymId,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final snapshot = await _payments
          .where('gymId', isEqualTo: gymId)
          .where('paidAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
          .where('paidAt', isLessThan: Timestamp.fromDate(to))
          .orderBy('paidAt', descending: true)
          // P-13.1: bir rapor sorgusu en fazla 2000 kayıt okur (BR-DSH-07).
          .limit(ReportLimits.queryLimit)
          .get();
      return ReportLimits.ensureWithin(_fromSnapshot(snapshot));
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Üyelikten bağımsız ödeme kaydeder (ör. PT ücreti). Tutar sıfırdan büyük
  /// olmalıdır.
  // BR-MBR-15
  Future<void> addPayment({
    required AppUser actor,
    required AppUser member,
    required PaymentType type,
    required double amount,
    required PaymentMethod method,
    required DateTime now,
    String? note,
  }) async {
    final gymId = actor.gymId;
    if (gymId == null || member.gymId != gymId) {
      throw const ValidationFailure(memberLeftMessage);
    }
    if (amount <= 0) {
      throw const ValidationFailure(MembershipValidators.paymentAmountMessage);
    }
    final text = note?.trim() ?? '';
    final payment = Payment(
      id: '',
      gymId: gymId,
      memberId: member.id,
      memberName: member.fullName,
      type: type,
      amount: amount,
      method: method,
      paidAt: now,
      note: text.isEmpty ? null : text,
      status: PaymentStatus.completed,
      createdBy: actor.id,
    );
    try {
      await _payments.add({
        ...payment.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Ödemeyi iptal eder. Ödeme silinmez ve tutarı değişmez: yalnızca `status`,
  /// `voidReason` ve `voidedAt` alanları yazılır (Security Rules başka alanın
  /// değişmesine izin vermez). İşlem kaydı aynı toplu yazmadadır.
  // BR-MBR-16
  Future<void> voidPayment({
    required AppUser actor,
    required Payment payment,
    required String reason,
    required DateTime now,
  }) async {
    final text = reason.trim();
    final reasonError = MembershipValidators.cancelReason(text);
    if (reasonError != null) throw ValidationFailure(reasonError);
    try {
      final snapshot = await _payments.doc(payment.id).get();
      final data = snapshot.data();
      if (data == null) throw const NotFoundFailure();
      if (data['status'] != PaymentStatus.completed.value) {
        throw const ValidationFailure(alreadyVoidedMessage);
      }
      final batch = _firestore.batch();
      batch.update(_payments.doc(payment.id), {
        'status': PaymentStatus.voided.value,
        'voidReason': text,
        'voidedAt': Timestamp.fromDate(now),
      });
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: payment.gymId,
        action: AuditAction.paymentVoided,
        targetType: Collections.payments,
        targetId: payment.id,
        summary:
            '${payment.memberName} ödemesi iptal edildi: '
            '${Formatters.money(payment.amount)}',
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-13.1
  /// Salonun [from] anından sonraki ödemeleri, yeniden eskiye; canlı dinlenir.
  /// Salon ana sayfasındaki "Bu ayın geliri" kartı ayın ilk anını verir.
  Stream<List<Payment>> watchGymPaymentsSince({
    required String gymId,
    required DateTime from,
  }) {
    return _payments
        .where('gymId', isEqualTo: gymId)
        .where('paidAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .orderBy('paidAt', descending: true)
        .limit(ReportLimits.queryLimit)
        .snapshots()
        .map(_fromSnapshot)
        .handleError((Object error) => throw mapFailure(error));
  }
}
