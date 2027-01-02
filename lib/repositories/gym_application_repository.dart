// P-5.1, P-5.2, P-13.1 – `gym_applications` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/collections.dart';
import '../core/constants/notification_texts.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/gym.dart';
import '../models/gym_application.dart';
import '../services/firebase_providers.dart';
import 'audit_log_repository.dart';
import 'notification_repository.dart';

final gymApplicationRepositoryProvider = Provider<GymApplicationRepository>(
  (ref) => GymApplicationRepository(
    ref.watch(firestoreProvider),
    auditLogs: ref.watch(auditLogRepositoryProvider),
    notifications: ref.watch(notificationRepositoryProvider),
  ),
);

/// Başvuru formunun alanları.
class GymApplicationInput {
  const GymApplicationInput({
    required this.gymName,
    required this.city,
    required this.address,
    required this.phone,
    this.description,
  });

  final String gymName;
  final String city;
  final String address;
  final String phone;
  final String? description;

  Map<String, dynamic> toMap() {
    final text = description?.trim() ?? '';
    return {
      'gymName': gymName.trim(),
      'city': city,
      'address': address.trim(),
      'phone': phone.trim(),
      'description': text.isEmpty ? FieldValue.delete() : text,
    };
  }
}

class GymApplicationRepository {
  GymApplicationRepository(
    this._firestore, {
    AuditLogRepository? auditLogs,
    NotificationRepository? notifications,
  }) : auditLogs = auditLogs ?? AuditLogRepository(_firestore),
       notifications = notifications ?? NotificationRepository(_firestore);

  static const String needsNoGymMessage =
      'Salon başvurusu yapabilmek için bir salona bağlı olmamalısınız.';

  final FirebaseFirestore _firestore;
  final AuditLogRepository auditLogs;
  final NotificationRepository notifications;

  CollectionReference<Map<String, dynamic>> get _applications =>
      _firestore.collection(Collections.gymApplications);

  /// Kullanıcının başvurusunu canlı dinler; başvuru yoksa null. Kayıt kimliği
  /// kullanıcının uid'sidir; bu yüzden bir kullanıcının tek başvurusu olur.
  // BR-GYM-02
  Stream<GymApplication?> watchApplication(String uid) {
    return _applications
        .doc(uid)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null
              ? null
              : GymApplication.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Yeni başvuru. Yalnızca bir salona bağlı olmayan kullanıcı yapabilir.
  // BR-GYM-01
  Future<void> submit({
    required AppUser user,
    required GymApplicationInput input,
  }) async {
    if (user.gymId != null) throw const ValidationFailure(needsNoGymMessage);
    try {
      final fields = input.toMap()
        ..removeWhere((key, value) => value is FieldValue);
      await _applications.doc(user.id).set({
        'applicantId': user.id,
        'applicantName': user.fullName,
        'applicantEmail': user.email,
        ...fields,
        'status': ApplicationStatus.pending.value,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Reddedilen başvuru aynı kayıt üzerinden yeniden gönderilir: durum
  /// yeniden "bekliyor" olur, ret nedeni ve karar bilgisi temizlenir.
  // BR-GYM-03
  Future<void> resubmit({
    required AppUser user,
    required GymApplicationInput input,
  }) async {
    if (user.gymId != null) throw const ValidationFailure(needsNoGymMessage);
    try {
      await _applications.doc(user.id).update({
        ...input.toMap(),
        'applicantId': user.id,
        'applicantName': user.fullName,
        'applicantEmail': user.email,
        'status': ApplicationStatus.pending.value,
        'rejectionReason': FieldValue.delete(),
        'reviewedBy': FieldValue.delete(),
        'reviewedAt': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-5.2
  static const String alreadyReviewedMessage =
      'Bu başvuru zaten sonuçlandırılmış.';

  /// Verilen durumdaki başvuruları yeniden eskiye, canlı dinler.
  Stream<List<GymApplication>> watchApplications(ApplicationStatus status) {
    return _applications
        .where('status', isEqualTo: status.value)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              GymApplication.fromMap(doc.id, doc.data()),
          ],
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Başvuru hâlâ bekliyor mu; başka bir yönetici bu arada sonuçlandırmış
  /// olabilir.
  Future<void> _ensurePending(String applicationId) async {
    final fresh = await _applications.doc(applicationId).get();
    if (fresh.data()?['status'] != ApplicationStatus.pending.value) {
      throw const ConflictFailure(alreadyReviewedMessage);
    }
  }

  /// Başvuruyu onaylar. Tek toplu yazmadır: salon varsayılan ayarlarla
  /// oluşturulur, başvuru onaylanır, başvuran salon yöneticisi yapılır,
  /// bildirim ve işlem kaydı yazılır; biri reddedilirse hiçbiri yazılmaz.
  // BR-GYM-05
  Future<String> approve({
    required AppUser actor,
    required GymApplication application,
  }) async {
    try {
      await _ensurePending(application.id);
      final gymRef = _firestore.collection(Collections.gyms).doc();
      final gym = Gym(
        id: gymRef.id,
        name: application.gymName,
        nameLower: Formatters.searchKey(application.gymName),
        ownerId: application.applicantId,
        applicationId: application.id,
        description: application.description,
        city: application.city,
        address: application.address,
        phone: application.phone,
        themeColor: AppConstants.defaultThemeColorHex,
        workingHours: DayHours.defaultWeek(
          open: AppConstants.defaultOpeningTime,
          close: AppConstants.defaultClosingTime,
        ),
        settings: GymSettings.defaults(),
        currentOccupancy: 0,
        status: GymStatus.active,
      );
      final batch = _firestore.batch();
      batch.set(gymRef, {
        ...gym.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.update(_applications.doc(application.id), {
        'status': ApplicationStatus.approved.value,
        'gymId': gymRef.id,
        'reviewedBy': actor.id,
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.update(
        _firestore.collection(Collections.users).doc(application.applicantId),
        {
          'role': UserRole.gymOwner.value,
          'gymId': gymRef.id,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
      notifications.addToBatch(
        batch,
        userId: application.applicantId,
        gymId: gymRef.id,
        type: NotificationType.gymApplicationResult,
        text: NotificationTexts.gymApproved(application.gymName),
        relatedType: Collections.gyms,
        relatedId: gymRef.id,
        createdBy: actor.id,
      );
      auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: gymRef.id,
        action: AuditAction.gymApproved,
        targetType: Collections.gyms,
        targetId: gymRef.id,
        summary: '${application.gymName} onaylandı',
      );
      await batch.commit();
      return gymRef.id;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Başvuruyu nedeniyle reddeder; başvurana bildirim ve işlem kaydıyla aynı
  /// toplu yazmada.
  // BR-GYM-06
  Future<void> reject({
    required AppUser actor,
    required GymApplication application,
    required String reason,
  }) async {
    final text = reason.trim();
    if (text.isEmpty) {
      throw const ValidationFailure('Ret nedeni en az 10 karakter olmalıdır.');
    }
    try {
      await _ensurePending(application.id);
      final batch = _firestore.batch();
      batch.update(_applications.doc(application.id), {
        'status': ApplicationStatus.rejected.value,
        'rejectionReason': text,
        'reviewedBy': actor.id,
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      notifications.addToBatch(
        batch,
        userId: application.applicantId,
        type: NotificationType.gymApplicationResult,
        text: NotificationTexts.gymRejected(text),
        relatedType: Collections.gymApplications,
        relatedId: application.id,
        createdBy: actor.id,
      );
      auditLogs.addToBatch(
        batch,
        actor: actor,
        action: AuditAction.gymRejected,
        targetType: Collections.gymApplications,
        targetId: application.id,
        summary: '${application.gymName} başvurusu reddedildi',
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-5.1
  /// Bekleyen başvuru geri çekilir; kayıt silinir.
  // BR-GYM-03
  Future<void> withdraw(String uid) async {
    try {
      await _applications.doc(uid).delete();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-13.1
  /// Bekleyen başvuru sayısı; toplama sorgusuyla (count).
  Future<int> countPending() async {
    try {
      final snapshot = await _applications
          .where('status', isEqualTo: ApplicationStatus.pending.value)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-13.1
  /// En yeni [limit] başvuru, durumu ne olursa olsun; canlı dinlenir.
  Stream<List<GymApplication>> watchLatest({int limit = 5}) {
    return _applications
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              GymApplication.fromMap(doc.id, doc.data()),
          ],
        )
        .handleError((Object error) => throw mapFailure(error));
  }
}
