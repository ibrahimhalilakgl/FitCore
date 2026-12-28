// P-2.5 – Model testleri: `trainer_profiles`, `trainer_availability`, `trainer_clients`, `appointments`, `appointment_slots`, `trainer_reviews` (AC-2.1 – AC-2.3)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/appointment.dart';
import 'package:yenifit/models/appointment_slot.dart';
import 'package:yenifit/models/trainer_availability.dart';
import 'package:yenifit/models/trainer_client.dart';
import 'package:yenifit/models/trainer_profile.dart';
import 'package:yenifit/models/trainer_review.dart';

import 'documented_fields.dart';

void main() {
  group('trainer_profiles', () {
    final full = const TrainerProfile(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      userId: 'userId-değeri',
      fullName: 'fullName-değeri',
      fullNameLower: 'fullNameLower-değeri',
      bio: 'bio-değeri',
      specialties: [Specialty.strength, Specialty.mobility],
      experienceYears: 3,
      isAcceptingClients: true,
      isActive: true,
    );

    test('AC-2.1 trainer_profiles modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('trainer_profiles'));
    });

    test('AC-2.2 trainer_profiles: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = TrainerProfile.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 trainer_profiles: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = const TrainerProfile(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        userId: 'userId-değeri',
        fullName: 'fullName-değeri',
        fullNameLower: 'fullNameLower-değeri',
        specialties: [Specialty.strength, Specialty.mobility],
        experienceYears: 3,
        isAcceptingClients: true,
        isActive: true,
      );
      final map = minimal.toMap();
      for (final field in ['bio']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(
        () => TrainerProfile.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => TrainerProfile.fromMap('kayit-3', {
          for (final field in documentedFields('trainer_profiles')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('trainer_availability', () {
    final full = const TrainerAvailability(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      trainerId: 'trainerId-değeri',
      weekday: 3,
      startTime: 'startTime-değeri',
      endTime: 'endTime-değeri',
      isActive: true,
    );

    test(
      'AC-2.1 trainer_availability modelinin alanları docs/04 ile aynıdır',
      () {
        expect(
          full.toMap().keys.toSet(),
          documentedFields('trainer_availability'),
        );
      },
    );

    test(
      'AC-2.2 trainer_availability: toMap → fromMap dönüşümü veriyi korur',
      () {
        final copy = TrainerAvailability.fromMap(full.id, full.toMap());
        expect(copy.id, full.id);
        expect(copy.toMap(), full.toMap());
        expect(full.copyWith().toMap(), full.toMap());
      },
    );

    test('AC-2.3 trainer_availability: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = const TrainerAvailability(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        trainerId: 'trainerId-değeri',
        weekday: 3,
        startTime: 'startTime-değeri',
        endTime: 'endTime-değeri',
        isActive: true,
      );
      final map = minimal.toMap();
      expect(map.keys.toSet(), documentedFields('trainer_availability'));
      expect(map.values, everyElement(isNotNull));
      expect(
        () => TrainerAvailability.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => TrainerAvailability.fromMap('kayit-3', {
          for (final field in documentedFields('trainer_availability'))
            field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('trainer_clients', () {
    final full = TrainerClient(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      trainerId: 'trainerId-değeri',
      trainerName: 'trainerName-değeri',
      memberId: 'memberId-değeri',
      memberName: 'memberName-değeri',
      status: ClientStatus.values.first,
      source: ClientSource.values.first,
      sourceAppointmentId: 'sourceAppointmentId-değeri',
      startedAt: DateTime(2026, 12, 9, 14, 30),
      endedAt: DateTime(2026, 12, 9, 14, 30),
      createdBy: 'createdBy-değeri',
    );

    test('AC-2.1 trainer_clients modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('trainer_clients'));
    });

    test('AC-2.2 trainer_clients: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = TrainerClient.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 trainer_clients: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = TrainerClient(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        trainerId: 'trainerId-değeri',
        trainerName: 'trainerName-değeri',
        memberId: 'memberId-değeri',
        memberName: 'memberName-değeri',
        status: ClientStatus.values.first,
        source: ClientSource.values.first,
        startedAt: DateTime(2026, 12, 9, 14, 30),
        createdBy: 'createdBy-değeri',
      );
      final map = minimal.toMap();
      for (final field in ['sourceAppointmentId', 'endedAt']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => TrainerClient.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => TrainerClient.fromMap('kayit-3', {
          for (final field in documentedFields('trainer_clients')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('appointments', () {
    final full = Appointment(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      trainerId: 'trainerId-değeri',
      trainerName: 'trainerName-değeri',
      memberId: 'memberId-değeri',
      memberName: 'memberName-değeri',
      membershipId: 'membershipId-değeri',
      startAt: DateTime(2026, 12, 9, 14, 30),
      endAt: DateTime(2026, 12, 9, 14, 30),
      slotKey: 'slotKey-değeri',
      status: AppointmentStatus.values.first,
      memberNote: 'memberNote-değeri',
      responseNote: 'responseNote-değeri',
      cancelledBy: 'cancelledBy-değeri',
      cancelReason: 'cancelReason-değeri',
    );

    test('AC-2.1 appointments modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('appointments'));
    });

    test('AC-2.2 appointments: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = Appointment.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 appointments: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = Appointment(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        trainerId: 'trainerId-değeri',
        trainerName: 'trainerName-değeri',
        memberId: 'memberId-değeri',
        memberName: 'memberName-değeri',
        membershipId: 'membershipId-değeri',
        startAt: DateTime(2026, 12, 9, 14, 30),
        endAt: DateTime(2026, 12, 9, 14, 30),
        slotKey: 'slotKey-değeri',
        status: AppointmentStatus.values.first,
      );
      final map = minimal.toMap();
      for (final field in [
        'memberNote',
        'responseNote',
        'cancelledBy',
        'cancelReason',
      ]) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => Appointment.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => Appointment.fromMap('kayit-3', {
          for (final field in documentedFields('appointments')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('appointment_slots', () {
    final full = AppointmentSlot(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      trainerId: 'trainerId-değeri',
      memberId: 'memberId-değeri',
      appointmentId: 'appointmentId-değeri',
      slotKey: 'slotKey-değeri',
      startAt: DateTime(2026, 12, 9, 14, 30),
    );

    test('AC-2.1 appointment_slots modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('appointment_slots'));
    });

    test('AC-2.2 appointment_slots: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = AppointmentSlot.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 appointment_slots: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = AppointmentSlot(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        trainerId: 'trainerId-değeri',
        memberId: 'memberId-değeri',
        appointmentId: 'appointmentId-değeri',
        slotKey: 'slotKey-değeri',
        startAt: DateTime(2026, 12, 9, 14, 30),
      );
      final map = minimal.toMap();
      expect(map.keys.toSet(), documentedFields('appointment_slots'));
      expect(map.values, everyElement(isNotNull));
      expect(
        () => AppointmentSlot.fromMap('kayit-2', const {}),
        returnsNormally,
      );
      expect(
        () => AppointmentSlot.fromMap('kayit-3', {
          for (final field in documentedFields('appointment_slots')) field: 42,
        }),
        returnsNormally,
      );
    });
  });

  group('trainer_reviews', () {
    final full = const TrainerReview(
      id: 'kayit-1',
      gymId: 'gymId-değeri',
      trainerId: 'trainerId-değeri',
      memberId: 'memberId-değeri',
      memberName: 'memberName-değeri',
      appointmentId: 'appointmentId-değeri',
      rating: 3,
      comment: 'comment-değeri',
    );

    test('AC-2.1 trainer_reviews modelinin alanları docs/04 ile aynıdır', () {
      expect(full.toMap().keys.toSet(), documentedFields('trainer_reviews'));
    });

    test('AC-2.2 trainer_reviews: toMap → fromMap dönüşümü veriyi korur', () {
      final copy = TrainerReview.fromMap(full.id, full.toMap());
      expect(copy.id, full.id);
      expect(copy.toMap(), full.toMap());
      expect(full.copyWith().toMap(), full.toMap());
    });

    test('AC-2.3 trainer_reviews: boş isteğe bağlı alan yazılmaz, eksik alan hata vermez', () {
      final minimal = const TrainerReview(
        id: 'kayit-1',
        gymId: 'gymId-değeri',
        trainerId: 'trainerId-değeri',
        memberId: 'memberId-değeri',
        memberName: 'memberName-değeri',
        appointmentId: 'appointmentId-değeri',
        rating: 3,
      );
      final map = minimal.toMap();
      for (final field in ['comment']) {
        expect(map.containsKey(field), isFalse, reason: field);
      }
      expect(map.values, everyElement(isNotNull));
      expect(() => TrainerReview.fromMap('kayit-2', const {}), returnsNormally);
      expect(
        () => TrainerReview.fromMap('kayit-3', {
          for (final field in documentedFields('trainer_reviews')) field: 42,
        }),
        returnsNormally,
      );
    });
  });
}
