// P-5.1 – `gym_applications` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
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

  /// Bekleyen başvuru geri çekilir; kayıt silinir.
  // BR-GYM-03
  Future<void> withdraw(String uid) async {
    try {
      await _applications.doc(uid).delete();
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
