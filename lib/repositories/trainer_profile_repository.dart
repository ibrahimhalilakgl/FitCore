// P-4.4, P-8.2, P-12.4 – Antrenör profilleri: listeleme, atama ve antrenörlükten çıkarma
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/constants/notification_texts.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/formatters.dart';
import '../core/utils/slot_utils.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/trainer_client.dart';
import '../models/trainer_profile.dart';
import '../services/firebase_providers.dart';
import 'audit_log_repository.dart';
import 'notification_repository.dart';

final trainerProfileRepositoryProvider = Provider<TrainerProfileRepository>(
  (ref) => TrainerProfileRepository(
    ref.watch(firestoreProvider),
    auditLogs: ref.watch(auditLogRepositoryProvider),
    notifications: ref.watch(notificationRepositoryProvider),
  ),
);

class TrainerProfileRepository {
  TrainerProfileRepository(
    this._firestore, {
    AuditLogRepository? auditLogs,
    NotificationRepository? notifications,
  }) : _auditLogs = auditLogs ?? AuditLogRepository(_firestore),
       _notifications = notifications ?? NotificationRepository(_firestore);

  static const String upcomingAppointmentsMessage =
      'Önce antrenörün yaklaşan randevuları iptal edilmelidir.';

  final FirebaseFirestore _firestore;
  final AuditLogRepository _auditLogs;
  final NotificationRepository _notifications;

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _firestore.collection(Collections.trainerProfiles);
  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(Collections.users);

  // P-8.2
  /// Bir antrenörün profilini canlı dinler; kayıt yoksa null yayar.
  Stream<TrainerProfile?> watchProfile(String trainerId) {
    return _profiles
        .doc(trainerId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null
              ? null
              : TrainerProfile.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Antrenörün kendi tanıtım alanlarını günceller. Yalnızca bu dört alan
  /// yazılır; Security Rules antrenörün salonunu ya da etkinliğini
  /// değiştirmesine izin vermez.
  // FR-APT-01
  Future<void> updateOwnProfile({
    required String trainerId,
    required List<Specialty> specialties,
    required int experienceYears,
    required bool isAcceptingClients,
    String? bio,
  }) async {
    final specialtyError = AppointmentValidators.specialties(specialties);
    if (specialtyError != null) throw ValidationFailure(specialtyError);
    final text = bio?.trim() ?? '';
    try {
      await _profiles.doc(trainerId).update({
        'bio': text.isEmpty ? FieldValue.delete() : text,
        'specialties': [for (final item in specialties) item.value],
        'experienceYears': experienceYears,
        'isAcceptingClients': isAcceptingClients,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Salonun etkin antrenörlerini ada göre sıralı, canlı dinler.
  Stream<List<TrainerProfile>> watchGymTrainers(String gymId) {
    return _profiles
        .where('gymId', isEqualTo: gymId)
        .where('isActive', isEqualTo: true)
        .orderBy('fullNameLower')
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              TrainerProfile.fromMap(doc.id, doc.data()),
          ],
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Salonun üyeleri arasında ada göre önek araması ("Antrenör ekle").
  Future<List<AppUser>> searchGymMembers({
    required String gymId,
    String search = '',
    int limit = 20,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _users
          .where('gymId', isEqualTo: gymId)
          .where('role', isEqualTo: UserRole.member.value);
      final key = Formatters.searchKey(search);
      if (key.isNotEmpty) {
        query = query
            .where('fullNameLower', isGreaterThanOrEqualTo: key)
            .where('fullNameLower', isLessThan: '$key\uf8ff');
      }
      final snapshot = await query.orderBy('fullNameLower').limit(limit).get();
      return [
        for (final doc in snapshot.docs)
          if (doc.data()['isActive'] == true)
            AppUser.fromMap(doc.id, doc.data()),
      ];
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Üyeyi antrenör yapar. Tek toplu yazmadır: rol değişir, antrenör profili
  /// oluşturulur ya da yeniden etkinleştirilir, kullanıcıya bildirim gider ve
  /// işlem kaydı yazılır; biri reddedilirse hiçbiri yazılmaz.
  // BR-USR-03, BR-USR-04
  Future<void> assignTrainer({
    required AppUser actor,
    required AppUser user,
  }) async {
    final gymId = actor.gymId;
    if (gymId == null || user.gymId != gymId || user.role != UserRole.member) {
      throw const ValidationFailure(
        'Yalnızca kendi salonunuzdaki bir üyeyi antrenör yapabilirsiniz.',
      );
    }
    try {
      // P-12.4: profil sorguyla aranır (bkz. _profileOf).
      final existing = await _profileOf(gymId, user.id);
      final batch = _firestore.batch();
      batch.update(_users.doc(user.id), {
        'role': UserRole.trainer.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (existing != null) {
        // Daha önce antrenörlük yapmış: profili yeniden etkinleşir.
        batch.update(existing, {
          'fullName': user.fullName,
          'fullNameLower': user.fullNameLower,
          'isActive': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final profile = TrainerProfile(
          id: user.id,
          gymId: gymId,
          userId: user.id,
          fullName: user.fullName,
          fullNameLower: user.fullNameLower,
          specialties: const [],
          experienceYears: 0,
          isAcceptingClients: true,
          isActive: true,
        );
        batch.set(_profiles.doc(user.id), {
          ...profile.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      _notifications.addToBatch(
        batch,
        userId: user.id,
        gymId: gymId,
        type: NotificationType.trainerAssigned,
        text: NotificationTexts.trainerAssigned(),
        relatedType: Collections.trainerProfiles,
        relatedId: user.id,
        createdBy: actor.id,
      );
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: gymId,
        action: AuditAction.trainerAssigned,
        targetType: Collections.users,
        targetId: user.id,
        summary: '${user.fullName} antrenör yapıldı',
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  // P-12.4
  /// Kullanıcının [gymId] salonundaki antrenör profilinin kaydı; yoksa null.
  ///
  /// Profil kimliğiyle değil sorguyla aranır. Okuma kuralı kaydın salonuna
  /// baktığı için, var olmayan kaydı kimliğiyle okumak Security Rules
  /// tarafından reddedilir; salonu içeren sorgu ise kabul edilir ve kayıt
  /// yoksa boş döner.
  Future<DocumentReference<Map<String, dynamic>>?> _profileOf(
    String gymId,
    String userId,
  ) async {
    final snapshot = await _profiles
        .where('gymId', isEqualTo: gymId)
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();
    return snapshot.docs.isEmpty ? null : snapshot.docs.first.reference;
  }

  /// Antrenörün bekleyen ya da onaylı, gelecekteki bir randevusu var mı.
  /// Antrenörlükten çıkarma için gereken en küçük sorgudur; randevu
  /// repository'si küme 08'de yazılır.
  Future<bool> hasUpcomingAppointments({
    required String gymId,
    required String trainerId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(Collections.appointments)
          .where('gymId', isEqualTo: gymId)
          .where('trainerId', isEqualTo: trainerId)
          .where('startAt', isGreaterThan: Timestamp.now())
          .get();
      const open = ['pending', 'approved'];
      return snapshot.docs.any((doc) => open.contains(doc.data()['status']));
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Antrenörü yeniden üye yapar. Yaklaşan randevusu varsa işlem yapılmaz.
  /// Yoksa tek toplu yazmada rol üye olur, profil pasifleşir, etkin öğrenci
  /// ilişkileri sonlanır ve işlem kaydı yazılır. [byPlatformAdmin] true ise
  /// işlem, platform yöneticisinin rol değişikliği olarak kaydedilir.
  // BR-USR-05
  Future<void> removeTrainer({
    required AppUser actor,
    required AppUser trainer,
    bool byPlatformAdmin = false,
  }) async {
    final gymId = trainer.gymId;
    if (trainer.role != UserRole.trainer || gymId == null) {
      throw const ValidationFailure('Bu kullanıcı antrenör değil.');
    }
    try {
      if (await hasUpcomingAppointments(gymId: gymId, trainerId: trainer.id)) {
        throw const ValidationFailure(upcomingAppointmentsMessage);
      }
      final links = await _firestore
          .collection(Collections.trainerClients)
          .where('gymId', isEqualTo: gymId)
          .where('trainerId', isEqualTo: trainer.id)
          .where('status', isEqualTo: ClientStatus.active.value)
          .get();
      // P-12.4: profil sorguyla aranır (bkz. _profileOf).
      final profile = await _profileOf(gymId, trainer.id);

      final batch = _firestore.batch();
      batch.update(_users.doc(trainer.id), {
        'role': UserRole.member.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (profile != null) {
        batch.update(profile, {
          'isActive': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      for (final link in links.docs) {
        batch.update(link.reference, {
          'status': ClientStatus.ended.value,
          'endedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        gymId: gymId,
        action: byPlatformAdmin
            ? AuditAction.userRoleChanged
            : AuditAction.trainerRemoved,
        targetType: Collections.users,
        targetId: trainer.id,
        summary: byPlatformAdmin
            ? '${trainer.fullName}: ${UserRole.trainer.label} → '
                  '${UserRole.member.label}'
            : '${trainer.fullName} antrenörlükten çıkarıldı',
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// [trainerId] ile [memberId] arasındaki ilişkinin kayıt kimliği.
  static String clientLinkId(String trainerId, String memberId) =>
      TrainerClient.buildId(trainerId, memberId);
}
