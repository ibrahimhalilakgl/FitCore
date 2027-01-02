// P-13.1, P-13.3 – Sayım ve rapor sorguları testi (AC-13.1, AC-13.2, AC-13.3)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/app_constants.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/report_limits.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/appointment_repository.dart';
import 'package:yenifit/repositories/gym_application_repository.dart';
import 'package:yenifit/repositories/gym_repository.dart';
import 'package:yenifit/repositories/gym_visit_repository.dart';
import 'package:yenifit/repositories/membership_repository.dart';
import 'package:yenifit/repositories/payment_repository.dart';
import 'package:yenifit/repositories/trainer_client_repository.dart';
import 'package:yenifit/repositories/trainer_review_repository.dart';
import 'package:yenifit/repositories/user_repository.dart';

import '../appointment/appointment_test_data.dart';
import 'report_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final from = DateTime(2027, 1, 1);
  final to = DateTime(2027, 2, 1);

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  Future<void> set(String collection, String id, Map<String, dynamic> data) =>
      firestore.collection(collection).doc(id).set(data);

  test('AC-13.1 rapor sorgusu en fazla 2000 kayıt kabul eder; aşılırsa '
      '"Seçilen aralık çok geniş" hatası verir', () {
    final allowed = List.filled(AppConstants.reportMaxRecords, 0);
    expect(ReportLimits.ensureWithin(allowed), hasLength(2000));
    expect(ReportLimits.queryLimit, 2001);
    expect(
      () => ReportLimits.ensureWithin([...allowed, 0]),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'mesaj',
          'Seçilen aralık çok geniş; daha kısa bir aralık seçin.',
        ),
      ),
    );
    expect(AppConstants.reportMaxDays, 366);
  });

  test('AC-13.1 ödemeler salona ve tarih aralığına göre gelir: başlangıç '
      'dahil, bitiş hariç', () async {
    final repository = PaymentRepository(firestore);
    final records = {
      'ilkAn': payment(from, 100),
      'ortada': payment(DateTime(2027, 1, 15, 12), 200),
      'sonAn': payment(DateTime(2027, 1, 31, 23, 59, 59), 300),
      'sonraki': payment(to, 400),
      'onceki': payment(DateTime(2026, 12, 31, 23, 59), 500),
      'baskaSalon': payment(DateTime(2027, 1, 10), 600, gymId: 'g2'),
    };
    for (final entry in records.entries) {
      await set('payments', entry.key, entry.value.toMap());
    }

    final payments = await repository.fetchGymPayments(
      gymId: 'g1',
      from: from,
      to: to,
    );
    // Yeniden eskiye.
    expect(payments.map((p) => p.amount).toList(), [300, 200, 100]);

    // Ana sayfadaki "Bu ayın geliri" kartı: ayın ilk anından sonrası, canlı.
    final live = await repository
        .watchGymPaymentsSince(gymId: 'g1', from: from)
        .first;
    expect(live.map((p) => p.amount).toList(), [400, 300, 200, 100]);
  });

  test(
    'AC-13.1 aralıkta verilen üyelikler oluşturulma zamanına göre gelir',
    () async {
      final repository = MembershipRepository(firestore);
      Future<void> add(String id, DateTime createdAt, {String gymId = 'g1'}) =>
          set('memberships', id, {
            ...membership('u-$id', gymId: gymId).toMap(),
            'createdAt': Timestamp.fromDate(createdAt),
          });
      await add('ocak', DateTime(2027, 1, 20));
      await add('ocakBasi', from);
      await add('subat', to);
      await add('aralik', DateTime(2026, 12, 20));
      await add('baskaSalon', DateTime(2027, 1, 12), gymId: 'g2');

      final memberships = await repository.fetchCreatedBetween(
        gymId: 'g1',
        from: from,
        to: to,
      );

      expect(memberships.map((m) => m.id).toList(), ['ocak', 'ocakBasi']);
    },
  );

  test('AC-13.2 aralıktaki girişler ve bugünkü giriş sayısı salona göre gelir', () async {
    final repository = GymVisitRepository(firestore);
    Future<void> add(String id, DateTime checkInAt, {String gymId = 'g1'}) =>
        set('gym_visits', id, {...visit(checkInAt).toMap(), 'gymId': gymId});
    await add('dun', DateTime(2027, 1, 19, 22));
    await add('sabah', DateTime(2027, 1, 20, 7));
    await add('aksam', DateTime(2027, 1, 20, 19));
    await add('baskaSalon', DateTime(2027, 1, 20, 9), gymId: 'g2');
    await add('subat', DateTime(2027, 2, 3));

    final visits = await repository.fetchVisitsBetween(
      gymId: 'g1',
      from: from,
      to: to,
    );
    expect(visits.map((v) => v.id).toList(), ['aksam', 'sabah', 'dun']);
    // Bugünkü giriş: günün ilk anından sonrası; kayıtlar indirilmeden sayılır.
    expect(
      await repository.countVisitsSince(
        gymId: 'g1',
        from: DateTime(2027, 1, 20),
      ),
      3,
    );
    expect(
      await repository.countVisitsSince(gymId: 'g1', from: DateTime(2027, 3)),
      0,
    );
  });

  test('AC-13.3 salonun aralıktaki randevuları ve antrenörün bekleyen talep '
      'sayısı', () async {
    final repository = AppointmentRepository(firestore);
    await seedAppointment(
      firestore,
      id: 'a1',
      start: DateTime(2027, 1, 10, 10),
    );
    await seedAppointment(
      firestore,
      id: 'a2',
      start: DateTime(2027, 1, 12, 10),
      status: 'completed',
    );
    await seedAppointment(firestore, id: 'a3', start: DateTime(2027, 2, 2, 10));
    await seedAppointment(
      firestore,
      id: 'baskaAntrenor',
      start: DateTime(2027, 1, 11, 10),
      trainerId: 't2',
      trainerName: 'Ayşe Antrenör',
    );
    await seedAppointment(
      firestore,
      id: 'baskaSalon',
      start: DateTime(2027, 1, 13, 10),
      gymId: 'g2',
      trainerId: 't9',
    );

    final inRange = await repository.fetchGymAppointmentsBetween(
      gymId: 'g1',
      from: from,
      to: to,
    );
    // Başlangıca göre eskiden yeniye.
    expect(inRange.map((a) => a.id).toList(), ['a1', 'baskaAntrenor', 'a2']);
    // t1'in bekleyen talepleri: a1 ve a3 (a2 tamamlandı).
    Future<int> pending(String trainerId, DateTime now) =>
        repository.countPendingRequests(trainerId: trainerId, now: now);
    expect(await pending('t1', DateTime(2027, 1, 5)), 2);
    // P-13.3: başlangıcı geçmiş talep sayılmaz.
    expect(await pending('t1', DateTime(2027, 1, 20)), 1);
    expect(await pending('t2', DateTime(2027, 1, 5)), 1);
    expect(await pending('yok', DateTime(2027, 1, 5)), 0);
  });

  test('AC-13.3 antrenörün etkin öğrenci sayısı ve puan özeti', () async {
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    await seedClientLink(firestore, memberId: 'u2', memberName: 'Ayşe Demir');
    await seedClientLink(
      firestore,
      memberId: 'u3',
      memberName: 'Eski Öğrenci',
      status: 'ended',
    );
    await seedClientLink(
      firestore,
      memberId: 'u4',
      memberName: 'Başkasının',
      trainerId: 't2',
    );

    expect(
      await TrainerClientRepository(firestore).countActiveClients('t1'),
      2,
    );

    final reviews = TrainerReviewRepository(firestore);
    final none = await reviews.fetchRatingSummary(gymId: 'g1', trainerId: 't1');
    expect(none.count, 0);

    Future<void> review(String id, int rating, {String trainerId = 't1'}) =>
        set('trainer_reviews', id, {
          'gymId': 'g1',
          'trainerId': trainerId,
          'memberId': 'u1',
          'memberName': 'Ali Kaya',
          'appointmentId': id,
          'rating': rating,
        });
    await review('r1', 5);
    await review('r2', 4);
    await review('r3', 4);
    await review('baskasi', 1, trainerId: 't2');

    final summary = await reviews.fetchRatingSummary(
      gymId: 'g1',
      trainerId: 't1',
    );
    expect(summary.count, 3);
    expect(summary.average, closeTo(4.33, 0.01));
  });

  test('AC-13.3 platform sayıları: bekleyen başvuru, salon ve kullanıcı '
      'sayıları; en yeni beş başvuru', () async {
    final applications = GymApplicationRepository(firestore);
    for (var index = 0; index < 7; index++) {
      await set('gym_applications', 'b$index', {
        'applicantId': 'b$index',
        'applicantName': 'Başvuran $index',
        'applicantEmail': 'b$index@ornek.com',
        'gymName': 'Salon $index',
        'city': 'İzmir',
        'address': 'Adres',
        'phone': '2321234567',
        'status': index < 3
            ? 'pending'
            : (index.isEven ? 'approved' : 'rejected'),
        'createdAt': Timestamp.fromDate(DateTime(2027, 1, 1 + index)),
      });
    }
    expect(await applications.countPending(), 3);
    final latest = await applications.watchLatest().first;
    expect(latest.map((a) => a.gymName).toList(), [
      'Salon 6',
      'Salon 5',
      'Salon 4',
      'Salon 3',
      'Salon 2',
    ]);

    final gyms = GymRepository(firestore);
    await set('gyms', 'g2', {'name': 'İkinci', 'status': 'active'});
    await set('gyms', 'g3', {'name': 'Askıdaki', 'status': 'suspended'});
    expect(await gyms.countByStatus(GymStatus.active), 2);
    expect(await gyms.countByStatus(GymStatus.suspended), 1);

    // seedTrainerGym: bir salon yöneticisi, bir antrenör, bir üye yazar.
    final users = UserRepository(firestore);
    await seedMember(firestore, 'u2', 'Ayşe Demir');
    await seedMember(firestore, 'admin1', 'Platform', role: 'super_admin');
    expect(await users.countUsers(), 5);
    expect(await users.countUsers(role: UserRole.member), 2);
    expect(await users.countUsers(role: UserRole.trainer), 1);
    expect(await users.countUsers(role: UserRole.gymOwner), 1);
    expect(await users.countUsers(role: UserRole.superAdmin), 1);
  });
}
