// P-2.5 – Model testleri: `users`, `roles`, `audit_logs`, `gyms`, `gym_applications` (AC-2.1 – AC-2.3)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/audit_log.dart';
import 'package:yenifit/models/gym.dart';
import 'package:yenifit/models/gym_application.dart';
import 'package:yenifit/models/role.dart';

import 'documented_fields.dart';

void main() {
  group('users', () {
    final full = AppUser(
      id: 'kayit-1',
      email: 'email-değeri',
      fullName: 'fullName-değeri',
      fullNameLower: 'fullNameLower-değeri',
      phone: 'phone-değeri',
      birthDate: DateTime(2026, 12, 9, 14, 30),
      gender: Gender.values.first,
      heightCm: 72.5,
      role: UserRole.values.first,
      gymId: 'gymId-değeri',
      isActive: true,
    );

    test('AC-2.1 users modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('users'));
    });

    test('AC-2.2 users: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = AppUser.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test(
      'AC-2.3 users: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez',
      () {
        final minimal = AppUser(
          id: 'kayit-1',
          email: 'email-değeri',
          fullName: 'fullName-değeri',
          fullNameLower: 'fullNameLower-değeri',
          role: UserRole.values.first,
          isActive: true,
        );
        final map = minimal.toMap();
        for (final field in [
          'phone',
          'birthDate',
          'gender',
          'heightCm',
          'gymId',
        ]) {
          expect(map.containsKey(field), isFalse, reason: field);
        }
        expect(map.values, everyElement(isNotNull));
        expect(() => AppUser.fromMap('kayit-2', const {}), returnsNormally);
        expect(
          () => AppUser.fromMap('kayit-3', {
            for (final field in documentedFields('users')) field: 42,
          }),
          returnsNormally,
        );
      },
    );
  });

  group('roles', () {
    final full = const Role(
      id: 'kayit-1',
      name: 'name-değeri',
      description: 'description-değeri',
      permissions: ['membership.manage', 'visit.manage'],
      isSystem: true,
      sortOrder: 3,
      updatedBy: 'updatedBy-değeri',
    );

    test('AC-2.1 roles modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('roles'));
    });

    test('AC-2.2 roles: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = Role.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test(
      'AC-2.3 roles: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez',
      () {
        final minimal = const Role(
          id: 'kayit-1',
          name: 'name-değeri',
          description: 'description-değeri',
          permissions: ['membership.manage', 'visit.manage'],
          isSystem: true,
          sortOrder: 3,
        );
        final map = minimal.toMap();
        for (final field in ['updatedBy']) {
          expect(map.containsKey(field), isFalse, reason: field);
        }
        expect(map.values, everyElement(isNotNull));
        expect(() => Role.fromMap('kayit-2', const {}), returnsNormally);
        expect(
          () => Role.fromMap('kayit-3', {
            for (final field in documentedFields('roles')) field: 42,
          }),
          returnsNormally,
        );
      },
    );
  });

  group('audit_logs', () {
    final full = AuditLog(
      id: 'kayit-1',
      actorId: 'actorId-değeri',
      actorName: 'actorName-değeri',
      actorRole: UserRole.values.first,
      gymId: 'gymId-değeri',
      action: AuditAction.values.first,
      targetType: 'targetType-değeri',
      targetId: 'targetId-değeri',
      summary: 'summary-değeri',
    );

    test('AC-2.1 audit_logs modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('audit_logs'));
    });

    test('AC-2.2 audit_logs: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = AuditLog.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 audit_logs: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = AuditLog(
        id: 'kayit-1',
        actorId: 'actorId-değeri',
        actorName: 'actorName-değeri',
        actorRole: UserRole.values.first,
        action: AuditAction.values.first,
        targetType: 'targetType-değeri',
        targetId: 'targetId-değeri',
        summary: 'summary-değeri',
      );
      final map = minimal.toMap();
      for (final field in ['gymId']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => AuditLog.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => AuditLog.fromMap('kayit-3', {
          for (final field in documentedFields('audit_logs')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('gyms', () {
    final full = Gym(
      id: 'kayit-1',
      name: 'name-değeri',
      nameLower: 'nameLower-değeri',
      ownerId: 'ownerId-değeri',
      applicationId: 'applicationId-değeri',
      description: 'description-değeri',
      city: 'city-değeri',
      address: 'address-değeri',
      phone: 'phone-değeri',
      themeColor: 'themeColor-değeri',
      workingHours: {
        'mon': const DayHours(open: '07:00', close: '23:00', closed: false),
        'sun': const DayHours(open: '09:00', close: '18:00', closed: true),
      },
      settings: GymSettings.defaults(),
      currentOccupancy: 3,
      status: GymStatus.values.first,
    );

    test('AC-2.1 gyms modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('gyms'));
    });

    test('AC-2.2 gyms: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = Gym.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test(
      'AC-2.3 gyms: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez',
      () {
        final minimal = Gym(
          id: 'kayit-1',
          name: 'name-değeri',
          nameLower: 'nameLower-değeri',
          ownerId: 'ownerId-değeri',
          applicationId: 'applicationId-değeri',
          city: 'city-değeri',
          address: 'address-değeri',
          phone: 'phone-değeri',
          themeColor: 'themeColor-değeri',
          workingHours: {
            'mon': const DayHours(open: '07:00', close: '23:00', closed: false),
            'sun': const DayHours(open: '09:00', close: '18:00', closed: true),
          },
          settings: GymSettings.defaults(),
          currentOccupancy: 3,
          status: GymStatus.values.first,
        );
        final map = minimal.toMap();
        for (final field in ['description']) {
          expect(map.containsKey(field), isFalse, reason: field);
        }
        expect(map.values, everyElement(isNotNull));
        expect(() => Gym.fromMap('kayit-2', const {}), returnsNormally);
        expect(
          () => Gym.fromMap('kayit-3', {
            for (final field in documentedFields('gyms')) field: 42,
          }),
          returnsNormally,
        );
      },
    );
  });

  group('gym_applications', () {
    final full = GymApplication(
      id: 'kayit-1',
      applicantId: 'applicantId-değeri',
      applicantName: 'applicantName-değeri',
      applicantEmail: 'applicantEmail-değeri',
      gymName: 'gymName-değeri',
      city: 'city-değeri',
      address: 'address-değeri',
      phone: 'phone-değeri',
      description: 'description-değeri',
      status: ApplicationStatus.values.first,
      rejectionReason: 'rejectionReason-değeri',
      reviewedBy: 'reviewedBy-değeri',
      reviewedAt: DateTime(2026, 12, 9, 14, 30),
      gymId: 'gymId-değeri',
    );

    test('AC-2.1 gym_applications modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('gym_applications'));
    });

    test('AC-2.2 gym_applications: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = GymApplication.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 gym_applications: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = GymApplication(
        id: 'kayit-1',
        applicantId: 'applicantId-değeri',
        applicantName: 'applicantName-değeri',
        applicantEmail: 'applicantEmail-değeri',
        gymName: 'gymName-değeri',
        city: 'city-değeri',
        address: 'address-değeri',
        phone: 'phone-değeri',
        status: ApplicationStatus.values.first,
      );
      final map = minimal.toMap();
      for (final field in [
        'description',
        'rejectionReason',
        'reviewedBy',
        'reviewedAt',
        'gymId',
      ]) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(
        () => GymApplication.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => GymApplication.fromMap('kayit-3', {
          for (final field in documentedFields('gym_applications')) field: 42,
        }),
        returnsNormally,
      );
    });
  });
}
