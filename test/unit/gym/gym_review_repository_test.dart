// P-5.2 – Başvuru onayı ve reddi testleri (AC-5.4, AC-5.6, AC-5.7)
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/app_constants.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/theme/theme_colors.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/gym.dart';
import 'package:yenifit/models/gym_application.dart';
import 'package:yenifit/repositories/gym_application_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late GymApplicationRepository repository;
  const admin = AppUser(
    id: 'admin1',
    email: 'admin@ornek.com',
    fullName: 'Platform Yöneticisi',
    fullNameLower: 'platform yöneticisi',
    role: UserRole.superAdmin,
    isActive: true,
  );
  const applicant = AppUser(
    id: 'uye1',
    email: 'ayse@ornek.com',
    fullName: 'Ayşe Kaya',
    fullNameLower: 'ayşe kaya',
    role: UserRole.member,
    isActive: true,
  );

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = GymApplicationRepository(firestore);
    await firestore.collection('users').doc('uye1').set({...applicant.toMap()});
    await repository.submit(
      user: applicant,
      input: const GymApplicationInput(
        gymName: 'IŞIK Spor',
        city: 'İzmir',
        address: 'Örnek Mah. 1. Sok. No: 1',
        phone: '2321234567',
        description: 'Kordon şubesi',
      ),
    );
  });

  Future<GymApplication> pending() async =>
      (await repository.watchApplication('uye1').first)!;

  test('AC-5.4 onay toplu yazması beş kaydı birlikte yazar', () async {
    final gymId = await repository.approve(
      actor: admin,
      application: await pending(),
    );

    final gym = (await firestore.collection('gyms').doc(gymId).get()).data()!;
    expect(gym['name'], 'IŞIK Spor');
    expect(gym['ownerId'], 'uye1');
    expect(gym['applicationId'], 'uye1');
    final application = await pending();
    expect(application.status, ApplicationStatus.approved);
    expect(application.gymId, gymId);
    expect(application.reviewedBy, 'admin1');
    expect(application.reviewedAt, isNotNull);
    final user = (await firestore.collection('users').doc('uye1').get())
        .data()!;
    expect(user['role'], 'gym_owner');
    expect(user['gymId'], gymId);
    final notifications = await firestore.collection('notifications').get();
    expect(notifications.docs, hasLength(1));
    expect(notifications.docs.single.data()['userId'], 'uye1');
    expect(notifications.docs.single.data()['type'], 'gym_application_result');
    expect(
      notifications.docs.single.data()['title'],
      'Salon başvurunuz onaylandı',
    );
    expect(
      notifications.docs.single.data()['body'],
      "IŞIK Spor artık YeniFit'te. Salon ayarlarınızı tamamlayın.",
    );
    final logs = await firestore.collection('audit_logs').get();
    expect(logs.docs, hasLength(1));
    expect(logs.docs.single.data()['action'], 'gym.approved');
    expect(logs.docs.single.data()['targetId'], gymId);
  });

  test('AC-5.7 yeni salon varsayılan ayarlarla, her gün 07:00–23:00 ve '
      'doluluk 0 ile oluşur', () async {
    final gymId = await repository.approve(
      actor: admin,
      application: await pending(),
    );

    final gym = Gym.fromMap(
      gymId,
      (await firestore.collection('gyms').doc(gymId).get()).data()!,
    );
    final defaults = GymSettings.defaults();
    expect(gym.settings.capacity, defaults.capacity);
    expect(gym.settings.freezeMaxDays, defaults.freezeMaxDays);
    expect(
      gym.settings.appointmentCancelHours,
      defaults.appointmentCancelHours,
    );
    expect(
      gym.settings.sessionDurationMinutes,
      defaults.sessionDurationMinutes,
    );
    expect(gym.settings.modules.ptAppointments, isTrue);
    expect(gym.settings.modules.supplements, isTrue);
    expect(gym.workingHours.keys.toList(), DayHours.weekdays);
    for (final day in gym.workingHours.values) {
      expect(day.open, '07:00');
      expect(day.close, '23:00');
      expect(day.closed, isFalse);
    }
    expect(gym.currentOccupancy, 0);
    expect(gym.status, GymStatus.active);
    expect(gym.nameLower, 'ışık spor');
    expect(gym.city, 'İzmir');
    expect(gym.description, 'Kordon şubesi');
    // Varsayılan tema rengi docs/05 Bölüm 2.1'deki renkle aynıdır.
    expect(gym.themeColor, ThemeColors.defaultOption.hex);
    expect(AppConstants.defaultThemeColorHex, ThemeColors.defaultOption.hex);
    expect(
      File('docs/05-ui-ux-guidelines.md').readAsStringSync(),
      contains(
        '| Turuncu (varsayılan) | `${AppConstants.defaultThemeColorHex}` |',
      ),
    );
  });

  test('AC-5.6 ret: başvuru nedeniyle reddedilir, bildirim ve işlem kaydı '
      'oluşur; nedensiz ret engellenir', () async {
    await expectLater(
      repository.reject(
        actor: admin,
        application: await pending(),
        reason: '   ',
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect((await pending()).status, ApplicationStatus.pending);

    await repository.reject(
      actor: admin,
      application: await pending(),
      reason: 'Adres bilgisi eksik yazılmış.',
    );

    final application = await pending();
    expect(application.status, ApplicationStatus.rejected);
    expect(application.rejectionReason, 'Adres bilgisi eksik yazılmış.');
    expect(application.reviewedBy, 'admin1');
    final notification = (await firestore.collection('notifications').get())
        .docs
        .single
        .data();
    expect(notification['title'], 'Salon başvurunuz reddedildi');
    expect(notification['body'], 'Neden: Adres bilgisi eksik yazılmış.');
    expect(
      (await firestore.collection('audit_logs').get()).docs.single
          .data()['action'],
      'gym.rejected',
    );
    expect((await firestore.collection('gyms').get()).docs, isEmpty);
    expect(
      (await firestore.collection('users').doc('uye1').get()).data()!['role'],
      'member',
    );
  });

  test(
    'AC-5.4 sonuçlandırılmış başvuru yeniden onaylanamaz ve reddedilemez',
    () async {
      final stale = await pending();
      await repository.approve(actor: admin, application: stale);

      final conflict = isA<ConflictFailure>().having(
        (f) => f.message,
        'mesaj',
        'Bu başvuru zaten sonuçlandırılmış.',
      );
      await expectLater(
        repository.approve(actor: admin, application: stale),
        throwsA(conflict),
      );
      await expectLater(
        repository.reject(
          actor: admin,
          application: stale,
          reason: 'Geç kalmış bir ret nedeni',
        ),
        throwsA(conflict),
      );
      expect((await firestore.collection('gyms').get()).docs, hasLength(1));
    },
  );

  test('AC-5.4 başvurular duruma göre listelenir', () async {
    expect(
      await repository.watchApplications(ApplicationStatus.pending).first,
      hasLength(1),
    );
    expect(
      await repository.watchApplications(ApplicationStatus.approved).first,
      isEmpty,
    );

    await repository.approve(actor: admin, application: await pending());

    expect(
      await repository.watchApplications(ApplicationStatus.pending).first,
      isEmpty,
    );
    expect(
      (await repository.watchApplications(ApplicationStatus.approved).first)
          .single
          .gymName,
      'IŞIK Spor',
    );
  });
}
