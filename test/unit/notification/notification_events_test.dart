// P-12.4 – Bildirim olayları denetimi (AC-12.10)
//
// docs/modules/notification.md Bölüm 5'teki, ikinci öncelikli olmayan her olay
// gerçek repository ile tetiklenir ve dört koşul denetlenir:
// 1. Bildirim, işlemle aynı toplu yazmada oluşur (BR-NTF-01).
// 2. Alıcı, tür, başlık ve metin tablodakiyle aynıdır.
// 3. İşlemi yapan kendi işlemi için bildirim almaz (BR-NTF-03).
// 4. Gönderen ile alıcı aynı salondadır; yalnızca platform yöneticisi her
//    kullanıcıya bildirim gönderir (BR-NTF-07).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yenifit/core/utils/date_utils.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/exercise.dart';
import 'package:yenifit/models/membership_package.dart';
import 'package:yenifit/models/supplement_plan.dart';
import 'package:yenifit/models/trainer_profile.dart';
import 'package:yenifit/repositories/appointment_repository.dart';
import 'package:yenifit/repositories/gym_application_repository.dart';
import 'package:yenifit/repositories/membership_repository.dart';
import 'package:yenifit/repositories/supplement_plan_repository.dart';
import 'package:yenifit/repositories/trainer_profile_repository.dart';
import 'package:yenifit/repositories/workout_program_repository.dart';

import '../appointment/appointment_test_data.dart';

/// Kaç toplu yazma açıldığını sayan sahte Firestore.
class CountingFirestore extends FakeFirebaseFirestore {
  int batchCount = 0;

  @override
  WriteBatch batch() {
    batchCount++;
    return super.batch();
  }
}

const AppUser admin = AppUser(
  id: 'admin1',
  email: 'admin@ornek.com',
  fullName: 'Platform Yöneticisi',
  fullNameLower: 'platform yöneticisi',
  role: UserRole.superAdmin,
  isActive: true,
);

const AppUser applicant = AppUser(
  id: 'basvuran1',
  email: 'ayse@ornek.com',
  fullName: 'Ayşe Kaya',
  fullNameLower: 'ayşe kaya',
  role: UserRole.member,
  isActive: true,
);

void main() {
  late CountingFirestore firestore;
  final now = DateTime(2027, 1, 20, 8);
  // 21 Ocak 2027 Perşembe, 10:00
  final appointmentStart = DateTime(2027, 1, 21, 10);
  const when = '21 Ocak Per, 10:00';

  setUpAll(() => initializeDateFormatting('tr_TR'));

  setUp(() async {
    firestore = CountingFirestore();
    await seedTrainerGym(firestore);
    await firestore.collection('users').doc(admin.id).set(admin.toMap());
    await firestore
        .collection('users')
        .doc(applicant.id)
        .set(applicant.toMap());
  });

  Future<Set<String>> notificationIds() async => {
    for (final doc in (await firestore.collection('notifications').get()).docs)
      doc.id,
  };

  /// [action] işlemini çalıştırır ve işlemin tam olarak bir bildirim
  /// oluşturduğunu, bildirimin beklenen alanları taşıdığını denetler.
  Future<Map<String, dynamic>> expectEvent(
    Future<void> Function() action, {
    required AppUser actor,
    required String recipient,
    required String type,
    required String title,
    required Object body,
    required String relatedType,
  }) async {
    final before = await notificationIds();
    final batchesBefore = firestore.batchCount;

    await action();

    // 1. İşlem ve bildirim tek toplu yazmadadır.
    expect(
      firestore.batchCount - batchesBefore,
      1,
      reason: 'toplu yazma sayısı',
    );
    final created = [
      for (final doc
          in (await firestore.collection('notifications').get()).docs)
        if (!before.contains(doc.id)) doc.data(),
    ];
    expect(created, hasLength(1), reason: 'oluşan bildirim sayısı');
    final notification = created.single;
    // 2. Alıcı, tür, başlık ve metin.
    expect(notification['userId'], recipient);
    expect(notification['type'], type);
    expect(notification['title'], title);
    expect(notification['body'], body);
    expect(notification['relatedType'], relatedType);
    expect(notification['relatedId'], isNotEmpty);
    expect(notification['isRead'], isFalse);
    // 3. İşlemi yapan kendi işlemi için bildirim almaz.
    expect(notification['createdBy'], actor.id);
    expect(notification['userId'], isNot(actor.id));
    // 4. Gönderen ile alıcı aynı salonda; platform yöneticisi herkese.
    if (actor.role != UserRole.superAdmin) {
      final receiver =
          (await firestore.collection('users').doc(recipient).get()).data()!;
      expect(actor.gymId, isNotNull);
      expect(receiver['gymId'], actor.gymId);
      expect(notification['gymId'], actor.gymId);
    }
    return notification;
  }

  group('salon başvurusu', () {
    late GymApplicationRepository repository;

    setUp(() async {
      repository = GymApplicationRepository(firestore);
      await repository.submit(
        user: applicant,
        input: const GymApplicationInput(
          gymName: 'Işık Spor',
          city: 'İzmir',
          address: 'Örnek Mah. 1. Sok. No: 1',
          phone: '2321234567',
        ),
      );
    });

    test(
      'AC-12.10 başvuru onaylandı → başvurana gym_application_result',
      () async {
        final application = (await repository
            .watchApplication(applicant.id)
            .first)!;
        await expectEvent(
          () => repository.approve(actor: admin, application: application),
          actor: admin,
          recipient: applicant.id,
          type: 'gym_application_result',
          title: 'Salon başvurunuz onaylandı',
          body: "Işık Spor artık YeniFit'te. Salon ayarlarınızı tamamlayın.",
          relatedType: 'gyms',
        );
      },
    );

    test(
      'AC-12.10 başvuru reddedildi → başvurana gym_application_result',
      () async {
        final application = (await repository
            .watchApplication(applicant.id)
            .first)!;
        await expectEvent(
          () => repository.reject(
            actor: admin,
            application: application,
            reason: 'Adres bilgisi doğrulanamadı.',
          ),
          actor: admin,
          recipient: applicant.id,
          type: 'gym_application_result',
          title: 'Salon başvurunuz reddedildi',
          body: 'Neden: Adres bilgisi doğrulanamadı.',
          relatedType: 'gym_applications',
        );
      },
    );
  });

  group('üyelik', () {
    late MembershipRepository repository;
    const monthly = MembershipPackage(
      id: 'p1',
      gymId: 'g1',
      name: 'Aylık',
      durationDays: 30,
      price: 1500,
      isActive: true,
    );

    setUp(() => repository = MembershipRepository(firestore));

    Future<String> valid({DateTime? end}) => seedMembership(
      firestore,
      memberId: 'u1',
      memberName: 'Ali Kaya',
      start: DateTime(2027, 1, 1),
      end: end ?? DateTime(2027, 2, 15, 23, 59, 59, 999),
    );

    test('AC-12.10 üyelik verildi → üyeye membership_granted', () async {
      await expectEvent(
        () => repository.grantMembership(
          actor: owner,
          member: memberAli,
          package: monthly,
          startDate: DateTime(2027, 1, 20),
          now: now,
        ),
        actor: owner,
        recipient: 'u1',
        type: 'membership_granted',
        title: 'Üyeliğiniz başladı',
        body: 'Aylık üyeliğiniz 18 Şubat 2027 tarihine kadar geçerli.',
        relatedType: 'memberships',
      );
    });

    test('AC-12.10 üyelik donduruldu → üyeye membership_frozen', () async {
      final id = await valid();
      await expectEvent(
        () => repository.freeze(
          actor: owner,
          membershipId: id,
          freezeMaxDays: 30,
          now: now,
        ),
        actor: owner,
        recipient: 'u1',
        type: 'membership_frozen',
        title: 'Üyeliğiniz donduruldu',
        body: 'Üyeliğiniz yeniden başlatılana kadar salona giriş yapamazsınız.',
        relatedType: 'memberships',
      );
    });

    test(
      'AC-12.10 üyelik yeniden başlatıldı → üyeye membership_granted',
      () async {
        final id = await valid();
        await repository.freeze(
          actor: owner,
          membershipId: id,
          freezeMaxDays: 30,
          now: now,
        );
        final notification = await expectEvent(
          () => repository.resume(
            actor: owner,
            membershipId: id,
            freezeMaxDays: 30,
            now: now.add(const Duration(days: 5)),
          ),
          actor: owner,
          recipient: 'u1',
          type: 'membership_granted',
          title: 'Üyeliğiniz yeniden başladı',
          body: startsWith('Yeni bitiş tarihiniz: '),
          relatedType: 'memberships',
        );
        // Metindeki tarih, üyeliğin yeni bitiş tarihidir.
        final end =
            ((await firestore.collection('memberships').doc(id).get())
                        .data()!['endDate']
                    as Timestamp)
                .toDate();
        expect(end.isAfter(DateTime(2027, 2, 16)), isTrue);
        expect(
          notification['body'],
          'Yeni bitiş tarihiniz: ${AppDateUtils.date(end)}.',
        );
      },
    );

    test('AC-12.10 üyelik iptal edildi → üyeye membership_cancelled', () async {
      final id = await valid();
      await expectEvent(
        () => repository.cancel(
          actor: owner,
          membershipId: id,
          reason: 'Üye başka şehre taşındı.',
          now: now,
        ),
        actor: owner,
        recipient: 'u1',
        type: 'membership_cancelled',
        title: 'Üyeliğiniz iptal edildi',
        body: 'Neden: Üye başka şehre taşındı.',
        relatedType: 'memberships',
      );
    });

    test(
      'AC-12.10 hatırlatma gönderildi → üyeye membership_expiring',
      () async {
        final id = await valid(end: DateTime(2027, 1, 25, 23, 59, 59, 999));
        await expectEvent(
          () =>
              repository.sendReminder(actor: owner, membershipId: id, now: now),
          actor: owner,
          recipient: 'u1',
          type: 'membership_expiring',
          title: 'Üyeliğiniz bitmek üzere',
          body: matches(RegExp(r'^Üyeliğinizin bitmesine \d+ gün kaldı\.$')),
          relatedType: 'memberships',
        );
      },
    );
  });

  test(
    'AC-12.10 kullanıcı antrenör yapıldı → kullanıcıya trainer_assigned',
    () async {
      final repository = TrainerProfileRepository(firestore);
      await expectEvent(
        () => repository.assignTrainer(actor: owner, user: memberAli),
        actor: owner,
        recipient: 'u1',
        type: 'trainer_assigned',
        title: 'Antrenör olarak atandınız',
        body: 'Profilinizi ve müsaitlik saatlerinizi tanımlayın.',
        relatedType: 'trainer_profiles',
      );
    },
  );

  group('randevu', () {
    late AppointmentRepository repository;
    const profile = TrainerProfile(
      id: 't1',
      gymId: 'g1',
      userId: 't1',
      fullName: 'Deniz Antrenör',
      fullNameLower: 'deniz antrenör',
      specialties: [Specialty.strength],
      experienceYears: 4,
      isAcceptingClients: true,
      isActive: true,
    );

    setUp(() async {
      repository = AppointmentRepository(firestore);
      await seedMembership(
        firestore,
        id: 'm1',
        memberId: 'u1',
        start: DateTime(2027, 1, 1),
        end: DateTime(2027, 1, 30, 23, 59, 59, 999),
      );
    });

    test('AC-12.10 randevu talebi → antrenöre appointment_requested', () async {
      await expectEvent(
        () => repository.requestAppointment(
          member: memberAli,
          trainer: profile,
          slot: (
            startAt: appointmentStart,
            endAt: appointmentStart.add(const Duration(hours: 1)),
            slotKey: SlotUtils.slotKeyFor(appointmentStart),
          ),
          now: now,
        ),
        actor: memberAli,
        recipient: 't1',
        type: 'appointment_requested',
        title: 'Yeni randevu talebi',
        body: 'Ali Kaya, $when için randevu istedi.',
        relatedType: 'appointments',
      );
    });

    test('AC-12.10 talep onaylandı → üyeye appointment_approved', () async {
      final id = await seedAppointment(firestore, start: appointmentStart);
      await expectEvent(
        () => repository.approve(actor: trainer, appointmentId: id, now: now),
        actor: trainer,
        recipient: 'u1',
        type: 'appointment_approved',
        title: 'Randevunuz onaylandı',
        body: 'Deniz Antrenör ile $when randevunuz onaylandı.',
        relatedType: 'appointments',
      );
    });

    test('AC-12.10 talep reddedildi → üyeye appointment_rejected', () async {
      final id = await seedAppointment(firestore, start: appointmentStart);
      await expectEvent(
        () => repository.reject(actor: trainer, appointmentId: id),
        actor: trainer,
        recipient: 'u1',
        type: 'appointment_rejected',
        title: 'Randevu talebiniz reddedildi',
        body: 'Deniz Antrenör, $when talebinizi reddetti.',
        relatedType: 'appointments',
      );
    });

    test('AC-12.10 antrenör randevuyu iptal etti → üyeye '
        'appointment_cancelled, nedeniyle', () async {
      final id = await seedAppointment(
        firestore,
        start: appointmentStart,
        status: 'approved',
      );
      await expectEvent(
        () => repository.cancelByTrainer(
          actor: trainer,
          appointmentId: id,
          reason: 'Salon o gün kapalı olacak.',
        ),
        actor: trainer,
        recipient: 'u1',
        type: 'appointment_cancelled',
        title: 'Randevu iptal edildi',
        body: '$when randevusu iptal edildi. Neden: Salon o gün kapalı olacak.',
        relatedType: 'appointments',
      );
    });

    test('AC-12.10 üye randevuyu iptal etti → antrenöre '
        'appointment_cancelled', () async {
      final id = await seedAppointment(
        firestore,
        start: appointmentStart,
        status: 'approved',
      );
      await expectEvent(
        () => repository.cancelByMember(
          actor: memberAli,
          appointmentId: id,
          cancelHours: 12,
          now: now,
        ),
        actor: memberAli,
        recipient: 't1',
        type: 'appointment_cancelled',
        title: 'Randevu iptal edildi',
        body: '$when randevusu iptal edildi.',
        relatedType: 'appointments',
      );
    });
  });

  test('AC-12.10 program yayınlandı → üyeye program_assigned', () async {
    final repository = WorkoutProgramRepository(firestore);
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    const squat = Exercise(
      id: 'e1',
      gymId: 'global',
      name: 'Squat',
      nameLower: 'squat',
      muscleGroup: MuscleGroup.legs,
      equipment: Equipment.barbell,
      difficulty: Difficulty.intermediate,
      isActive: true,
      createdBy: 'admin',
    );
    final programId = await repository.createProgram(
      actor: trainer,
      memberId: 'u1',
      memberName: 'Ali Kaya',
      title: 'Başlangıç',
      goal: ProgramGoal.muscleGain,
      daysPerWeek: 2,
      startDate: DateTime(2027, 1, 4),
    );
    for (final day in [1, 2]) {
      await repository.addRow(
        programId: programId,
        dayNumber: day,
        dayTitle: 'Gün $day',
        exercise: squat,
        sets: 3,
        reps: '8-12',
        restSeconds: 90,
      );
    }

    await expectEvent(
      () => repository.publish(actor: trainer, programId: programId),
      actor: trainer,
      recipient: 'u1',
      type: 'program_assigned',
      title: 'Yeni antrenman programınız hazır',
      body: 'Deniz Antrenör sizin için "Başlangıç" programını hazırladı.',
      relatedType: 'workout_programs',
    );
  });

  test(
    'AC-12.10 takviye planı hazırlandı → üyeye supplement_plan_assigned',
    () async {
      final repository = SupplementPlanRepository(firestore);
      await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');

      await expectEvent(
        () => repository.createPlan(
          actor: trainer,
          memberId: 'u1',
          memberName: 'Ali Kaya',
          title: 'Kas Kazanım Planı',
          items: const [
            SupplementPlanItem(
              supplementId: 's1',
              supplementName: 'Whey Protein',
              dosage: 'Günde 1 ölçek',
              timing: SupplementTiming.postWorkout,
            ),
          ],
          startDate: DateTime(2027, 1, 4),
        ),
        actor: trainer,
        recipient: 'u1',
        type: 'supplement_plan_assigned',
        title: 'Yeni takviye planınız hazır',
        body: 'Deniz Antrenör sizin için bir takviye planı hazırladı.',
        relatedType: 'supplement_plans',
      );
    },
  );
}
