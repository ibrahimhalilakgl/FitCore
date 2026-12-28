// P-2.5 – Model testleri: `membership_packages`, `memberships`, `payments`, `gym_visits` (AC-2.1 – AC-2.3)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/gym_visit.dart';
import 'package:yenifit/models/membership.dart';
import 'package:yenifit/models/membership_package.dart';
import 'package:yenifit/models/payment.dart';

import 'documented_fields.dart';

void main() {
  group('membership_packages', () {
    final full = const MembershipPackage(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      name: 'name-değeri',
      description: 'description-değeri',
      durationDays: 3,
      price: 72.5,
      isActive: true,
    );

    test(
      'AC-2.1 membership_packages modelinin alanları docs/04 ile aynıdır',
      () {
        expect(
          full.toMap().keys.toSet(),
          documentedFields('membership_packages'),
        );
      },
    );

    test(
      'AC-2.2 membership_packages: toMap → fromMap dönüşümü veriyi korur',
      () {
        final copy = MembershipPackage.fromMap(full.id, full.toMap());
        expect(copy.id, full.id);
        expect(copy.toMap(), full.toMap());
        expect(full.copyWith().toMap(), full.toMap());
      },
    );

    test('AC-2.3 membership_packages: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = const MembershipPackage(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        name: 'name-değeri',
        durationDays: 3,
        price: 72.5,
        isActive: true,
      );
      final map = minimal.toMap();
      for (final field in ['description']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(
        () => MembershipPackage.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => MembershipPackage.fromMap('kayit-3', {
          for (final field in documentedFields('membership_packages'))
            field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('memberships', () {
    final full = Membership(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      memberId: 'memberId-değeri',
      memberName: 'memberName-değeri',
      packageId: 'packageId-değeri',
      packageName: 'packageName-değeri',
      durationDays: 3,
      price: 72.5,
      startDate: DateTime(2026, 12, 9, 14, 30),
      endDate: DateTime(2026, 12, 9, 14, 30),
      status: MembershipStatus.values.first,
      freezeStartDate: DateTime(2026, 12, 9, 14, 30),
      frozenDaysUsed: 3,
      cancelReason: 'cancelReason-değeri',
      cancelledAt: DateTime(2026, 12, 9, 14, 30),
      lastReminderAt: DateTime(2026, 12, 9, 14, 30),
      createdBy: 'createdBy-değeri',
    );

    test('AC-2.1 memberships modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('memberships'));
    });

    test('AC-2.2 memberships: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = Membership.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 memberships: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = Membership(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        memberId: 'memberId-değeri',
        memberName: 'memberName-değeri',
        packageId: 'packageId-değeri',
        packageName: 'packageName-değeri',
        durationDays: 3,
        price: 72.5,
        startDate: DateTime(2026, 12, 9, 14, 30),
        endDate: DateTime(2026, 12, 9, 14, 30),
        status: MembershipStatus.values.first,
        frozenDaysUsed: 3,
        createdBy: 'createdBy-değeri',
      );
      final map = minimal.toMap();
      for (final field in [
        'freezeStartDate',
        'cancelReason',
        'cancelledAt',
        'lastReminderAt',
      ]) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => Membership.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => Membership.fromMap('kayit-3', {
          for (final field in documentedFields('memberships')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('payments', () {
    final full = Payment(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      memberId: 'memberId-değeri',
      memberName: 'memberName-değeri',
      membershipId: 'membershipId-değeri',
      type: PaymentType.values.first,
      amount: 72.5,
      method: PaymentMethod.values.first,
      paidAt: DateTime(2026, 12, 9, 14, 30),
      note: 'note-değeri',
      status: PaymentStatus.values.first,
      voidReason: 'voidReason-değeri',
      voidedAt: DateTime(2026, 12, 9, 14, 30),
      createdBy: 'createdBy-değeri',
    );

    test('AC-2.1 payments modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('payments'));
    });

    test('AC-2.2 payments: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = Payment.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test(
      'AC-2.3 payments: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez',
      () {
        final minimal = Payment(
          id: 'kayit-1',
          gymId: 'gymId-değeri',
          memberId: 'memberId-değeri',
          memberName: 'memberName-değeri',
          type: PaymentType.values.first,
          amount: 72.5,
          method: PaymentMethod.values.first,
          paidAt: DateTime(2026, 12, 9, 14, 30),
          status: PaymentStatus.values.first,
          createdBy: 'createdBy-değeri',
        );
        final map = minimal.toMap();
        for (final field in [
          'membershipId',
          'note',
          'voidReason',
          'voidedAt',
        ]) {
          expect(map.containsKey(field), isFalse, reason: field);
        }
        expect(map.values, everyElement(isNotNull));
        expect(() => Payment.fromMap('kayit-2', const {}), returnsNormally);
        expect(
          () => Payment.fromMap('kayit-3', {
            for (final field in documentedFields('payments')) field: 42,
          }),
          returnsNormally,
        );
      },
    );
  });

  group('gym_visits', () {
    final full = GymVisit(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      memberId: 'memberId-değeri',
      memberName: 'memberName-değeri',
      membershipId: 'membershipId-değeri',
      checkInAt: DateTime(2026, 12, 9, 14, 30),
      checkOutAt: DateTime(2026, 12, 9, 14, 30),
      method: VisitMethod.values.first,
      autoClosed: true,
      createdBy: 'createdBy-değeri',
    );

    test('AC-2.1 gym_visits modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('gym_visits'));
    });

    test('AC-2.2 gym_visits: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = GymVisit.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 gym_visits: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = GymVisit(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        memberId: 'memberId-değeri',
        memberName: 'memberName-değeri',
        membershipId: 'membershipId-değeri',
        checkInAt: DateTime(2026, 12, 9, 14, 30),
        method: VisitMethod.values.first,
        autoClosed: true,
        createdBy: 'createdBy-değeri',
      );
      final map = minimal.toMap();
      for (final field in ['checkOutAt']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => GymVisit.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => GymVisit.fromMap('kayit-3', {
          for (final field in documentedFields('gym_visits')) field: 42,
        }),
        returnsNormally,
      );
    });
  });
}
