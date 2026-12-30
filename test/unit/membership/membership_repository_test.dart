// P-6.3 – Üyelik repository'si: listeleme ve toplu güncellemeler (AC-6.14)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/membership_repository.dart';

import 'membership_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late MembershipRepository repository;
  final now = DateTime(2027, 1, 20, 10);
  DateTime day(int month, int d, [bool end = false]) => end
      ? DateTime(2027, month, d, 23, 59, 59, 999)
      : DateTime(2027, month, d);

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = MembershipRepository(firestore);
  });

  Future<Map<String, dynamic>> read(String id) async =>
      (await firestore.collection('memberships').doc(id).get()).data()!;

  test('AC-6.14 bitişi geçmiş active üyelik expired yapılır; diğerleri '
      'değişmez', () async {
    final ended = await seedMembership(
      firestore,
      memberId: 'u1',
      start: day(1, 1),
      end: day(1, 19, true),
    );
    final valid = await seedMembership(
      firestore,
      memberId: 'u2',
      start: day(1, 5),
      end: day(2, 3, true),
    );
    final endsToday = await seedMembership(
      firestore,
      memberId: 'u3',
      start: day(1, 1),
      end: day(1, 20, true),
    );
    final frozen = await seedMembership(
      firestore,
      memberId: 'u4',
      start: day(1, 1),
      end: day(1, 10, true),
      status: 'frozen',
      freezeStart: day(1, 5),
    );
    final otherGym = await seedMembership(
      firestore,
      memberId: 'u5',
      start: day(1, 1),
      end: day(1, 10, true),
      gymId: 'g2',
    );

    final count = await repository.expireEnded(gymId: 'g1', now: now);

    expect(count, 1);
    expect((await read(ended))['status'], 'expired');
    expect((await read(valid))['status'], 'active');
    expect((await read(endsToday))['status'], 'active');
    expect((await read(frozen))['status'], 'frozen');
    expect((await read(otherGym))['status'], 'active');
    // Kime, hangi paketle ve ne zaman satıldığı değişmez.
    expect((await read(ended))['memberId'], 'u1');
    expect(
      (await read(ended))['endDate'],
      Timestamp.fromDate(day(1, 19, true)),
    );
  });

  test('AC-6.14 toplu güncelleme bir toplu yazmanın kayıt sınırını aşmayacak '
      'biçimde parçalara bölünür', () async {
    const total = MembershipRepository.maxBatchWrites + 15;
    for (var i = 0; i < total; i++) {
      await seedMembership(
        firestore,
        memberId: 'u$i',
        start: day(1, 1),
        end: day(1, 10, true),
      );
    }

    final count = await repository.expireEnded(gymId: 'g1', now: now);

    expect(count, total);
    final remaining = await firestore
        .collection('memberships')
        .where('status', isEqualTo: 'active')
        .get();
    expect(remaining.docs, isEmpty);
  });

  test('AC-6.14 dondurma hakkı dolan dondurulmuş üyelik devam ettirilir; '
      'hakkı dolmayan dondurulmuş kalır', () async {
    // Dondurma hakkı 10 gün; 5 Ocak'ta donduruldu, bugün 20 Ocak: hak doldu.
    final exhausted = await seedMembership(
      firestore,
      memberId: 'u1',
      memberName: 'Ali Kaya',
      start: day(1, 1),
      end: day(1, 30, true),
      status: 'frozen',
      freezeStart: DateTime(2027, 1, 5, 9),
    );
    // 15 Ocak'ta donduruldu: 5 gün geçti, hak dolmadı.
    final recent = await seedMembership(
      firestore,
      memberId: 'u2',
      start: day(1, 1),
      end: day(1, 30, true),
      status: 'frozen',
      freezeStart: DateTime(2027, 1, 15, 9),
    );

    final count = await repository.resumeExhausted(
      actor: owner,
      gymId: 'g1',
      freezeMaxDays: 10,
      now: now,
    );

    expect(count, 1);
    final resumed = await read(exhausted);
    expect(resumed['status'], 'active');
    // Bitiş, kalan dondurma hakkı kadar (10 gün) ileri alınır.
    expect(resumed['endDate'], Timestamp.fromDate(day(2, 9, true)));
    expect(resumed['frozenDaysUsed'], 10);
    expect(resumed.containsKey('freezeStartDate'), isFalse);
    expect((await read(recent))['status'], 'frozen');

    final notification = (await firestore.collection('notifications').get())
        .docs
        .single
        .data();
    expect(notification['userId'], 'u1');
    expect(notification['type'], 'membership_granted');
    expect(notification['title'], 'Üyeliğiniz yeniden başladı');
    expect(notification['body'], 'Yeni bitiş tarihiniz: 9 Şubat 2027.');
    final log = (await firestore.collection('audit_logs').get()).docs.single
        .data();
    expect(log['action'], 'membership.resumed');
    expect(log['actorId'], 'sahip1');
    expect(log['summary'], 'Ali Kaya üyeliği yeniden başlatıldı');
  });

  test('AC-6.14 salonun listesi active, frozen ve expired üyelikleri içerir; '
      'iptal edilen ve başka salonun üyeliği gelmez', () async {
    await seedMembership(
      firestore,
      id: 'a',
      memberId: 'u1',
      start: day(1, 1),
      end: day(1, 30, true),
    );
    await seedMembership(
      firestore,
      id: 'f',
      memberId: 'u2',
      start: day(1, 1),
      end: day(2, 5, true),
      status: 'frozen',
    );
    await seedMembership(
      firestore,
      id: 'e',
      memberId: 'u3',
      start: day(1, 1),
      end: day(1, 10, true),
      status: 'expired',
    );
    await seedMembership(
      firestore,
      id: 'c',
      memberId: 'u4',
      start: day(1, 1),
      end: day(1, 30, true),
      status: 'cancelled',
    );
    await seedMembership(
      firestore,
      id: 'x',
      memberId: 'u5',
      start: day(1, 1),
      end: day(1, 30, true),
      gymId: 'g2',
    );

    final list = await repository.watchGymMemberships('g1').first;

    expect(list.map((m) => m.id).toList(), ['e', 'a', 'f']);
    expect(list.map((m) => m.status).toSet(), {
      MembershipStatus.expired,
      MembershipStatus.active,
      MembershipStatus.frozen,
    });
  });

  test('AC-6.14 üyenin üyelik geçmişi yeniden eskiye sıralanır', () async {
    await seedMembership(
      firestore,
      id: 'eski',
      memberId: 'u1',
      start: day(1, 1),
      end: day(1, 30, true),
      status: 'expired',
    );
    await seedMembership(
      firestore,
      id: 'yeni',
      memberId: 'u1',
      start: day(1, 31),
      end: day(3, 1, true),
    );
    await seedMembership(
      firestore,
      id: 'baskasi',
      memberId: 'u2',
      start: day(1, 1),
      end: day(1, 30, true),
    );

    final history = await repository
        .watchMemberHistory(gymId: 'g1', memberId: 'u1')
        .first;

    expect(history.map((m) => m.id).toList(), ['yeni', 'eski']);
  });
}
