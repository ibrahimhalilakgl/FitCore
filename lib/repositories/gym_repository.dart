// P-3.1, P-5.3 – P-5.5, P-13.1 – `gyms` koleksiyonunun veri erişimi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/gym.dart';
import '../services/firebase_providers.dart';
import 'audit_log_repository.dart';

final gymRepositoryProvider = Provider<GymRepository>(
  (ref) => GymRepository(
    ref.watch(firestoreProvider),
    auditLogs: ref.watch(auditLogRepositoryProvider),
  ),
);

class GymRepository {
  GymRepository(this._firestore, {AuditLogRepository? auditLogs})
    : _auditLogs = auditLogs ?? AuditLogRepository(_firestore);

  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogs;

  CollectionReference<Map<String, dynamic>> get _gyms =>
      _firestore.collection(Collections.gyms);

  // P-5.3
  /// Etkin salonları ada göre sıralı getirir. [search] ada göre önek
  /// aramasıdır; [city] verilirse yalnızca o şehirdekiler gelir. Askıdaki
  /// salonlar listede yer almaz.
  // BR-GYM-07
  Future<List<Gym>> fetchActiveGyms({
    String search = '',
    String? city,
    int limit = 50,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _gyms.where(
        'status',
        isEqualTo: GymStatus.active.value,
      );
      if (city != null) query = query.where('city', isEqualTo: city);
      final key = Formatters.searchKey(search);
      if (key.isNotEmpty) {
        query = query
            .where('nameLower', isGreaterThanOrEqualTo: key)
            .where('nameLower', isLessThan: '$key\uf8ff');
      }
      final snapshot = await query.orderBy('nameLower').limit(limit).get();
      return [for (final doc in snapshot.docs) Gym.fromMap(doc.id, doc.data())];
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-5.5
  /// Tüm salonları (etkin ve askıda) ada göre sıralı getirir; platform
  /// yöneticisinin Salonlar ekranı içindir.
  Future<List<Gym>> fetchAllGyms({String search = '', int limit = 50}) async {
    try {
      Query<Map<String, dynamic>> query = _gyms;
      final key = Formatters.searchKey(search);
      if (key.isNotEmpty) {
        query = query
            .where('nameLower', isGreaterThanOrEqualTo: key)
            .where('nameLower', isLessThan: '$key\uf8ff');
      }
      final snapshot = await query.orderBy('nameLower').limit(limit).get();
      return [for (final doc in snapshot.docs) Gym.fromMap(doc.id, doc.data())];
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Salonu askıya alır. Askıdaki salon listede görünmez ve o salonda yeni
  /// üyelik, giriş kaydı ve randevu oluşturulamaz (Security Rules); mevcut
  /// veriler silinmez.
  // BR-GYM-07
  Future<void> suspend({required AppUser actor, required Gym gym}) {
    return _setStatus(
      actor: actor,
      gym: gym,
      status: GymStatus.suspended,
      action: AuditAction.gymSuspended,
      summary: '${gym.name} askıya alındı',
    );
  }

  Future<void> reactivate({required AppUser actor, required Gym gym}) {
    return _setStatus(
      actor: actor,
      gym: gym,
      status: GymStatus.active,
      action: AuditAction.gymReactivated,
      summary: '${gym.name} yeniden açıldı',
    );
  }

  /// Durum değişikliği ve işlem kaydı aynı toplu yazmadadır.
  Future<void> _setStatus({
    required AppUser actor,
    required Gym gym,
    required GymStatus status,
    required AuditAction action,
    required String summary,
  }) async {
    try {
      final batch = _firestore.batch();
      batch.update(_gyms.doc(gym.id), {
        'status': status.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: gym.id,
        action: action,
        targetType: Collections.gyms,
        targetId: gym.id,
        summary: summary,
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-5.4
  /// Salon yöneticisinin kaydettiği ayarlar: profil, tema rengi, çalışma
  /// saatleri ve kurallar. İstek `ownerId`, `status`, `applicationId` ve
  /// `currentOccupancy` alanlarını içermez; ilk üçünü Security Rules da
  /// salon yöneticisine değiştirtmez. Ad değişince arama alanı da güncellenir.
  // BR-GYM-14
  Future<void> updateSettings(Gym gym) async {
    final name = gym.name.trim();
    final description = gym.description?.trim() ?? '';
    try {
      await _gyms.doc(gym.id).update({
        'name': name,
        'nameLower': Formatters.searchKey(name),
        'description': description.isEmpty ? FieldValue.delete() : description,
        'city': gym.city,
        'address': gym.address.trim(),
        'phone': gym.phone.trim(),
        'themeColor': gym.themeColor,
        'workingHours': {
          for (final entry in gym.workingHours.entries)
            entry.key: entry.value.toMap(),
        },
        'settings': gym.settings.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Salon kaydını canlı dinler; kayıt yoksa null yayar. Tema rengi ve salon
  /// ayarları bu kayıttan geldiği için değişiklik anında yansır.
  Stream<Gym?> watchGym(String gymId) {
    return _gyms
        .doc(gymId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null ? null : Gym.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  // P-13.1
  /// Verilen durumdaki salon sayısı; toplama sorgusuyla (count).
  Future<int> countByStatus(GymStatus status) async {
    try {
      final snapshot = await _gyms
          .where('status', isEqualTo: status.value)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
