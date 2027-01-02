// P-2.6, P-12.1 – Toplu yazma yardımcılarının testi (AC-2.7)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/collections.dart';
import 'package:yenifit/core/constants/notification_texts.dart';
import 'package:yenifit/models/app_notification.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/audit_log.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/audit_log_repository.dart';
import 'package:yenifit/repositories/notification_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() {
    firestore = FakeFirebaseFirestore();
  });

  test('AC-2.7 NotificationRepository.addToBatch toplu yazmaya tek bildirim '
      'ekler ve kendi başına yazmaz', () async {
    final batch = firestore.batch();

    NotificationRepository(firestore).addToBatch(
      batch,
      userId: 'uye1',
      gymId: 'salon1',
      type: NotificationType.membershipGranted,
      // P-12.1: başlık ve metin şablondan gelir.
      text: NotificationTexts.membershipGranted(
        '3 Aylık',
        DateTime(2027, 3, 1),
      ),
      relatedType: Collections.memberships,
      relatedId: 'uyelik1',
      createdBy: 'yonetici1',
    );

    // Toplu yazma gönderilmeden hiçbir kayıt oluşmaz.
    final before = await firestore.collection(Collections.notifications).get();
    expect(before.docs, isEmpty);

    await batch.commit();

    final after = await firestore.collection(Collections.notifications).get();
    expect(after.docs, hasLength(1));
    final saved = AppNotification.fromMap(
      after.docs.single.id,
      after.docs.single.data(),
    );
    expect(saved.userId, 'uye1');
    expect(saved.gymId, 'salon1');
    expect(saved.type, NotificationType.membershipGranted);
    expect(saved.title, 'Üyeliğiniz başladı');
    expect(
      saved.body,
      '3 Aylık üyeliğiniz 1 Mart 2027 tarihine kadar geçerli.',
    );
    expect(saved.relatedType, 'memberships');
    expect(saved.relatedId, 'uyelik1');
    expect(saved.isRead, isFalse);
    expect(saved.createdBy, 'yonetici1');
    expect(saved.createdAt, isNotNull);
  });

  test('AC-2.7 AuditLogRepository.addToBatch toplu yazmaya tek işlem kaydı '
      'ekler ve kendi başına yazmaz', () async {
    const actor = AppUser(
      id: 'yonetici1',
      email: 'yonetici@yenifit.com',
      fullName: 'Mehmet Demir',
      fullNameLower: 'mehmet demir',
      role: UserRole.gymOwner,
      gymId: 'salon1',
      isActive: true,
    );
    final batch = firestore.batch();

    AuditLogRepository(firestore).addToBatch(
      batch,
      actor: actor,
      gymId: 'salon1',
      action: AuditAction.trainerAssigned,
      targetType: Collections.users,
      targetId: 'uye2',
      summary: 'Ayşe Kaya antrenör yapıldı',
    );

    final before = await firestore.collection(Collections.auditLogs).get();
    expect(before.docs, isEmpty);

    await batch.commit();

    final after = await firestore.collection(Collections.auditLogs).get();
    expect(after.docs, hasLength(1));
    final saved = AuditLog.fromMap(
      after.docs.single.id,
      after.docs.single.data(),
    );
    expect(saved.actorId, 'yonetici1');
    expect(saved.actorName, 'Mehmet Demir');
    expect(saved.actorRole, UserRole.gymOwner);
    expect(saved.gymId, 'salon1');
    expect(saved.action, AuditAction.trainerAssigned);
    expect(saved.targetType, 'users');
    expect(saved.targetId, 'uye2');
    expect(saved.summary, 'Ayşe Kaya antrenör yapıldı');
    expect(saved.createdAt, isNotNull);
  });

  test(
    'AC-2.7 iki yardımcı aynı toplu yazmada birlikte kullanılabilir',
    () async {
      const actor = AppUser(
        id: 'admin1',
        email: 'admin@yenifit.com',
        fullName: 'Platform Yöneticisi',
        fullNameLower: 'platform yöneticisi',
        role: UserRole.superAdmin,
        isActive: true,
      );
      final batch = firestore.batch();

      NotificationRepository(firestore).addToBatch(
        batch,
        userId: 'basvuran1',
        type: NotificationType.gymApplicationResult,
        text: NotificationTexts.gymApproved('Güç Spor'),
        createdBy: actor.id,
      );
      AuditLogRepository(firestore).addToBatch(
        batch,
        actor: actor,
        action: AuditAction.gymApproved,
        targetType: Collections.gyms,
        targetId: 'salon9',
        summary: 'Güç Spor Salonu onaylandı',
      );
      await batch.commit();

      final notifications = await firestore
          .collection(Collections.notifications)
          .get();
      final logs = await firestore.collection(Collections.auditLogs).get();
      expect(notifications.docs, hasLength(1));
      expect(logs.docs, hasLength(1));
      // İsteğe bağlı alan verilmediyse kayda yazılmaz.
      expect(notifications.docs.single.data().containsKey('gymId'), isFalse);
      expect(logs.docs.single.data().containsKey('gymId'), isFalse);
    },
  );
}
