// P-10.2 – `supplement_plans` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/constants/notification_texts.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/supplement_utils.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/supplement_plan.dart';
import '../services/firebase_providers.dart';
import 'notification_repository.dart';

final supplementPlanRepositoryProvider = Provider<SupplementPlanRepository>(
  (ref) => SupplementPlanRepository(
    ref.watch(firestoreProvider),
    notifications: ref.watch(notificationRepositoryProvider),
  ),
);

class SupplementPlanRepository {
  SupplementPlanRepository(
    this._firestore, {
    NotificationRepository? notifications,
  }) : _notifications = notifications ?? NotificationRepository(_firestore);

  static const String notClientMessage = 'Bu üye artık öğrenciniz değil.';
  static const String archivedMessage = 'Arşivlenmiş plan değiştirilemez.';

  final FirebaseFirestore _firestore;
  final NotificationRepository _notifications;

  CollectionReference<Map<String, dynamic>> get _plans =>
      _firestore.collection(Collections.supplementPlans);

  static List<SupplementPlan> _fromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs) SupplementPlan.fromMap(doc.id, doc.data()),
  ];

  /// Antrenörün gördüğü: öğrencinin bütün planları (etkin üstte, sonra
  /// arşivlenenler); canlı dinlenir. Security Rules üyenin antrenörün etkin
  /// öğrencisi olmasını ister.
  Stream<List<SupplementPlan>> watchMemberPlans(String memberId) {
    return _plans
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map((snapshot) => SupplementUtils.sortPlans(_fromSnapshot(snapshot)))
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Üyenin gördüğü: kendi etkin planı; yoksa null. Canlı dinlenir.
  Stream<SupplementPlan?> watchActivePlan(String memberId) {
    return _plans
        .where('memberId', isEqualTo: memberId)
        .where('status', isEqualTo: PlanStatus.active.value)
        .snapshots()
        .map((snapshot) {
          final plans = SupplementUtils.sortPlans(_fromSnapshot(snapshot));
          return plans.isEmpty ? null : plans.first;
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Tek bir planı canlı dinler; kayıt yoksa null yayar.
  Stream<SupplementPlan?> watchPlan(String planId) {
    return _plans
        .doc(planId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null
              ? null
              : SupplementPlan.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Kalemler planla birlikte tek kayıt olarak yazılır; ayrı koleksiyon
  /// değildir. Kalem takviyenin adını kopyalar; uyarı metni kopyalanmaz.
  // BR-SUP-07
  static List<Map<String, dynamic>> _itemsToMap(
    List<SupplementPlanItem> items,
  ) => [for (final item in items) item.toMap()];

  static void _ensureValidItems(List<SupplementPlanItem> items) {
    final error = SupplementUtils.itemsError(items);
    if (error != null) throw ValidationFailure(error);
  }

  /// Öğrenci için plan oluşturur; planın kimliğini döndürür. Plan `active`
  /// olarak oluşur; taslak durumu yoktur. Tek toplu yazmadır: üyenin mevcut
  /// etkin planı `archived`, yeni plan `active` yapılır ve üyeye bildirim
  /// gider. Plan yalnızca antrenörün etkin öğrencisi için oluşturulabilir.
  // BR-SUP-03, BR-SUP-05
  Future<String> createPlan({
    required AppUser actor,
    required String memberId,
    required String memberName,
    required String title,
    required List<SupplementPlanItem> items,
    required DateTime startDate,
    DateTime? endDate,
    String? generalNote,
  }) async {
    _ensureValidItems(items);
    final gymId = actor.gymId;
    try {
      // İlişki kimliğiyle değil sorguyla aranır (kayıt yokken kimlikle okuma
      // reddedilir).
      final links = await _firestore
          .collection(Collections.trainerClients)
          .where('trainerId', isEqualTo: actor.id)
          .where('memberId', isEqualTo: memberId)
          .get();
      final isClient = links.docs.any(
        (doc) => doc.data()['status'] == ClientStatus.active.value,
      );
      if (gymId == null || !isClient) {
        throw const ValidationFailure(notClientMessage);
      }
      final current = await _plans
          .where('memberId', isEqualTo: memberId)
          .where('status', isEqualTo: PlanStatus.active.value)
          .get();
      final document = _plans.doc();
      final note = generalNote?.trim() ?? '';
      final plan = SupplementPlan(
        id: document.id,
        gymId: gymId,
        trainerId: actor.id,
        trainerName: actor.fullName,
        memberId: memberId,
        memberName: memberName,
        title: title.trim(),
        items: items,
        generalNote: note.isEmpty ? null : note,
        startDate: startDate,
        endDate: endDate,
        status: PlanStatus.active,
      );
      final batch = _firestore.batch();
      for (final doc in current.docs) {
        batch.update(doc.reference, {
          'status': PlanStatus.archived.value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      batch.set(document, {
        ...plan.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _notifications.addToBatch(
        batch,
        userId: memberId,
        gymId: gymId,
        type: NotificationType.supplementPlanAssigned,
        text: NotificationTexts.supplementPlanAssigned(actor.fullName),
        relatedType: Collections.supplementPlans,
        relatedId: document.id,
        createdBy: actor.id,
      );
      await batch.commit();
      return document.id;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Planın güncel kaydını okur; arşivlenmişse değişiklik reddedilir.
  // BR-SUP-06
  Future<void> _ensureEditable(String planId) async {
    final data = (await _plans.doc(planId).get()).data();
    if (data == null) throw const NotFoundFailure();
    if (data['status'] == PlanStatus.archived.value) {
      throw const ValidationFailure(archivedMessage);
    }
  }

  /// Etkin planı ve kalemlerini birlikte günceller; değişiklik üyeye anında
  /// yansır.
  // BR-SUP-06
  Future<void> updatePlan({
    required String planId,
    required String title,
    required List<SupplementPlanItem> items,
    required DateTime startDate,
    DateTime? endDate,
    String? generalNote,
  }) async {
    _ensureValidItems(items);
    try {
      await _ensureEditable(planId);
      final note = generalNote?.trim() ?? '';
      await _plans.doc(planId).update({
        'title': title.trim(),
        'items': _itemsToMap(items),
        'startDate': Timestamp.fromDate(startDate),
        'endDate': endDate == null
            ? FieldValue.delete()
            : Timestamp.fromDate(endDate),
        'generalNote': note.isEmpty ? FieldValue.delete() : note,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Planı arşivler. Arşivlenmiş plan geri açılamaz ve değiştirilemez.
  // BR-SUP-06
  Future<void> archive(String planId) async {
    try {
      await _ensureEditable(planId);
      await _plans.doc(planId).update({
        'status': PlanStatus.archived.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
