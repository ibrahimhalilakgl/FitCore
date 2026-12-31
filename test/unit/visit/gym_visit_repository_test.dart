// P-7.2 – Giriş-çıkış repository'si testleri (AC-7.7)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/membership.dart';
import 'package:yenifit/repositories/gym_visit_repository.dart';

import '../membership/membership_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late GymVisitRepository repository;
  final now = DateTime(2027, 1, 20, 10);
  const member = AppUser(
    id: 'u1',
    email: 'u1@ornek.com',
    fullName: 'Ali Kaya',
    fullNameLower: 'ali kaya',
    role: UserRole.member,
    gymId: 'g1',
    isActive: true,
  );
  final membership = Membership(
    id: 'm1',
    gymId: 'g1',
    memberId: 'u1',
    memberName: 'Ali Kaya',
    packageId: 'p1',
    packageName: 'Aylık',
    durationDays: 30,
    price: 1500,
    startDate: DateTime(2027, 1, 1),
    endDate: DateTime(2027, 1, 30, 23, 59, 59, 999),
    status: MembershipStatus.active,
    frozenDaysUsed: 0,
    createdBy: 'sahip1',
  );

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = GymVisitRepository(firestore);
    await seedGym(firestore);
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 0,
    });
  });

  Future<num> occupancy() async =>
      (await firestore.collection('gyms').doc('g1').get())
              .data()!['currentOccupancy']
          as num;
  Future<Map<String, dynamic>> visitData(String id) async =>
      (await firestore.collection('gym_visits').doc(id).get()).data()!;
  Future<String> seedVisit(
    String memberId,
    DateTime checkIn, {
    DateTime? checkOut,
    String gymId = 'g1',
  }) async {
    final doc = await firestore.collection('gym_visits').add({
      'gymId': gymId,
      'memberId': memberId,
      'memberName': memberId,
      'membershipId': 'm_$memberId',
      'checkInAt': Timestamp.fromDate(checkIn),
      'checkOutAt': checkOut == null ? null : Timestamp.fromDate(checkOut),
      'method': 'qr',
      'autoClosed': false,
      'createdBy': 'sahip1',
    });
    return doc.id;
  }

  test('AC-7.7 girişte kayıt oluşur ve doluluk sayacı bir artar', () async {
    final visit = await repository.checkIn(
      actor: owner,
      member: member,
      membership: membership,
      method: VisitMethod.qr,
      now: now,
    );

    final data = await visitData(visit.id);
    expect(data['gymId'], 'g1');
    expect(data['memberId'], 'u1');
    expect(data['memberName'], 'Ali Kaya');
    expect(data['membershipId'], 'm1');
    expect(data['checkInAt'], Timestamp.fromDate(now));
    expect(data['method'], 'qr');
    expect(data['autoClosed'], isFalse);
    expect(data['createdBy'], 'sahip1');
    // Çıkış alanı açıkça null yazılır; "içeridekiler" sorgusu buna bakar.
    expect(data.containsKey('checkOutAt'), isTrue);
    expect(data['checkOutAt'], isNull);
    expect(await occupancy(), 1);
    expect(visit.isOpen, isTrue);
  });

  test('AC-7.7 çıkışta çıkış zamanı yazılır ve sayaç bir azalır; elle işlem '
      'method: manual yazar', () async {
    final visit = await repository.checkIn(
      actor: owner,
      member: member,
      membership: membership,
      method: VisitMethod.manual,
      now: now,
    );
    expect((await visitData(visit.id))['method'], 'manual');
    final later = now.add(const Duration(hours: 1, minutes: 25));

    final closed = await repository.checkOut(visit: visit, now: later);

    final data = await visitData(visit.id);
    expect(data['checkOutAt'], Timestamp.fromDate(later));
    expect(data['memberId'], 'u1');
    expect(data['checkInAt'], Timestamp.fromDate(now));
    expect(await occupancy(), 0);
    expect(closed.isOpen, isFalse);
    expect(closed.checkOutAt, later);
  });

  test('AC-7.7 sayaç sıfırın altına inmez; çıkışı yapılmış kayıt yeniden '
      'kapatılamaz', () async {
    final visit = await repository.checkIn(
      actor: owner,
      member: member,
      membership: membership,
      method: VisitMethod.qr,
      now: now,
    );
    // Sayaç bir nedenle sıfıra düşmüş.
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 0,
    });

    await repository.checkOut(
      visit: visit,
      now: now.add(const Duration(hours: 1)),
    );
    expect(await occupancy(), 0);

    await expectLater(
      repository.checkOut(visit: visit, now: now.add(const Duration(hours: 2))),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'mesaj',
          'Bu üyenin çıkışı zaten yapılmış.',
        ),
      ),
    );
    expect(await occupancy(), 0);
  });

  test('AC-7.7 başka salonun üyesi için giriş kaydı oluşturulmaz', () async {
    await expectLater(
      repository.checkIn(
        actor: owner,
        member: member.copyWith(gymId: 'g2'),
        membership: membership,
        method: VisitMethod.qr,
        now: now,
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'mesaj',
          'Bu kullanıcı salonunuzun üyesi değil.',
        ),
      ),
    );
    expect((await firestore.collection('gym_visits').get()).docs, isEmpty);
    expect(await occupancy(), 0);
  });

  test('AC-7.7 kurallar girişi reddederse görevlinin anlayacağı neden '
      'gösterilir', () {
    expect(
      GymVisitRepository.checkInDenied(GymStatus.active).message,
      'Üyeliği geçerli değil.',
    );
    expect(
      GymVisitRepository.checkInDenied(null).message,
      'Üyeliği geçerli değil.',
    );
    expect(
      GymVisitRepository.checkInDenied(GymStatus.suspended).message,
      'Salonunuz askıda olduğu için giriş kaydı yapılamıyor.',
    );
  });

  test('AC-7.7 içeridekiler, bugünün kayıtları ve üyenin açık kaydı', () async {
    final inside1 = await seedVisit('u1', DateTime(2027, 1, 20, 8));
    final inside2 = await seedVisit('u2', DateTime(2027, 1, 20, 9));
    final left = await seedVisit(
      'u3',
      DateTime(2027, 1, 20, 7),
      checkOut: DateTime(2027, 1, 20, 8, 30),
    );
    await seedVisit(
      'u1',
      DateTime(2027, 1, 19, 18),
      checkOut: DateTime(2027, 1, 19, 19),
    );
    await seedVisit('u9', DateTime(2027, 1, 20, 9), gymId: 'g2');

    final open = await repository.watchOpenVisits('g1').first;
    final today = await repository
        .watchVisitsSince(gymId: 'g1', from: DateTime(2027, 1, 20))
        .first;

    expect(open.map((v) => v.id).toList(), [inside2, inside1]);
    expect(today.map((v) => v.id).toList(), [inside2, inside1, left]);
    expect(
      (await repository.fetchOpenVisit(gymId: 'g1', memberId: 'u1'))!.id,
      inside1,
    );
    expect(
      await repository.fetchOpenVisit(gymId: 'g1', memberId: 'u3'),
      isNull,
    );
    expect(
      await repository.fetchOpenVisit(gymId: 'g1', memberId: 'u9'),
      isNull,
    );
    expect(await repository.countOpenVisits('g1'), 2);
  });

  test('AC-7.7 üyenin geçmişi yeniden eskiye ve sınırla gelir; üye detayında '
      'son 10 kayıt gösterilir', () async {
    for (var day = 1; day <= 12; day++) {
      await seedVisit(
        'u1',
        DateTime(2027, 1, day, 9),
        checkOut: DateTime(2027, 1, day, 10),
      );
    }
    await seedVisit('u2', DateTime(2027, 1, 15, 9));

    final firstPage = await repository
        .watchOwnVisits(memberId: 'u1', limit: 5)
        .first;
    final recent = await repository
        .watchRecentMemberVisits(gymId: 'g1', memberId: 'u1')
        .first;

    expect(firstPage.map((v) => v.checkInAt.day).toList(), [12, 11, 10, 9, 8]);
    expect(recent, hasLength(10));
    expect(recent.first.checkInAt.day, 12);
    expect(recent.last.checkInAt.day, 3);
    expect(recent.every((v) => v.memberId == 'u1'), isTrue);
  });

  test(
    'AC-7.7 sayaç açık kayıt sayısından farklıysa gerçek sayıya eşitlenir',
    () async {
      await seedVisit('u1', DateTime(2027, 1, 20, 8));
      await seedVisit('u2', DateTime(2027, 1, 20, 9));
      await firestore.collection('gyms').doc('g1').update({
        'currentOccupancy': 7,
      });

      expect(await repository.reconcileOccupancy('g1'), isTrue);
      expect(await occupancy(), 2);
      // Zaten doğruysa dokunulmaz.
      expect(await repository.reconcileOccupancy('g1'), isFalse);
      expect(await occupancy(), 2);
    },
  );
}
