// P-6.5 – Dondurma, devam ettirme, iptal ve hatırlatma (AC-6.4, AC-6.11,
// AC-6.12, AC-6.15)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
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
  Future<List<Map<String, dynamic>>> all(String collection) async => [
    for (final doc in (await firestore.collection(collection).get()).docs)
      doc.data(),
  ];
  Matcher failsWith(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );
  Future<String> valid({
    int frozenDaysUsed = 0,
    DateTime? lastReminderAt,
    DateTime? end,
  }) => seedMembership(
    firestore,
    memberId: 'u1',
    memberName: 'Ali Kaya',
    start: day(1, 1),
    end: end ?? day(2, 15, true),
    frozenDaysUsed: frozenDaysUsed,
    lastReminderAt: lastReminderAt,
  );

  test('AC-6.11 dondurma hakkı sıfırken dondurma reddedilir', () async {
    final id = await valid();
    final used = await valid(frozenDaysUsed: 30);

    // Salonun dondurma hakkı 0 gün.
    await expectLater(
      repository.freeze(
        actor: owner,
        membershipId: id,
        freezeMaxDays: 0,
        now: now,
      ),
      failsWith('Bu üyeliğin dondurma hakkı kalmadı.'),
    );
    // Hakkın tamamı bu üyelikte kullanılmış.
    await expectLater(
      repository.freeze(
        actor: owner,
        membershipId: used,
        freezeMaxDays: 30,
        now: now,
      ),
      failsWith('Bu üyeliğin dondurma hakkı kalmadı.'),
    );
    expect((await read(id))['status'], 'active');
    expect(await all('notifications'), isEmpty);
    expect(await all('audit_logs'), isEmpty);
  });

  test('AC-6.11 geçerli üyelik dondurulur; üyeye bildirim ve işlem kaydı '
      'aynı anda yazılır', () async {
    final id = await valid();

    await repository.freeze(
      actor: owner,
      membershipId: id,
      freezeMaxDays: 30,
      now: now,
    );

    final data = await read(id);
    expect(data['status'], 'frozen');
    expect(data['freezeStartDate'], Timestamp.fromDate(now));
    expect(data['endDate'], Timestamp.fromDate(day(2, 15, true)));
    final notification = (await all('notifications')).single;
    expect(notification['userId'], 'u1');
    expect(notification['type'], 'membership_frozen');
    expect(notification['title'], 'Üyeliğiniz donduruldu');
    final log = (await all('audit_logs')).single;
    expect(log['action'], 'membership.frozen');
    expect(log['summary'], 'Ali Kaya üyeliği donduruldu');
  });

  test('AC-6.11 yalnızca geçerli üyelik dondurulabilir', () async {
    final ended = await valid(end: day(1, 15, true));
    final future = await seedMembership(
      firestore,
      memberId: 'u2',
      start: day(2, 1),
      end: day(3, 2, true),
    );
    final frozen = await seedMembership(
      firestore,
      memberId: 'u3',
      start: day(1, 1),
      end: day(2, 15, true),
      status: 'frozen',
      freezeStart: day(1, 10),
    );

    for (final id in [ended, future, frozen]) {
      await expectLater(
        repository.freeze(
          actor: owner,
          membershipId: id,
          freezeMaxDays: 30,
          now: now,
        ),
        failsWith('Yalnızca geçerli üyelikler dondurulabilir.'),
      );
    }
  });

  test('AC-6.4 dondurulan üyelik devam ettirilince bitiş dondurulan gün kadar '
      'ileri alınır', () async {
    final id = await valid();
    await repository.freeze(
      actor: owner,
      membershipId: id,
      freezeMaxDays: 30,
      now: now,
    );

    await repository.resume(
      actor: owner,
      membershipId: id,
      freezeMaxDays: 30,
      now: DateTime(2027, 1, 26, 18),
    );

    final data = await read(id);
    expect(data['status'], 'active');
    expect(data['endDate'], Timestamp.fromDate(day(2, 21, true)));
    expect(data['frozenDaysUsed'], 6);
    expect(data.containsKey('freezeStartDate'), isFalse);
    // Üye iki bildirim alır: dondurma ve yeniden başlama (TC-MBR-11).
    expect(
      (await all('notifications')).map((n) => n['type']).toList()..sort(),
      ['membership_frozen', 'membership_granted'],
    );
    expect((await all('audit_logs')).map((l) => l['action']).toSet(), {
      'membership.frozen',
      'membership.resumed',
    });
    // Dondurulmamış üyelik devam ettirilemez.
    await expectLater(
      repository.resume(
        actor: owner,
        membershipId: id,
        freezeMaxDays: 30,
        now: now,
      ),
      failsWith('Yalnızca dondurulmuş üyelikler devam ettirilebilir.'),
    );
  });

  test('AC-6.12 üyelik nedensiz iptal edilemez', () async {
    final id = await valid();

    for (final reason in ['', '   ', 'kısa']) {
      await expectLater(
        repository.cancel(
          actor: owner,
          membershipId: id,
          reason: reason,
          now: now,
        ),
        failsWith('İptal nedeni en az 5 karakter olmalıdır.'),
      );
    }
    expect((await read(id))['status'], 'active');
    expect(await all('notifications'), isEmpty);
  });

  test('AC-6.12 nedenle iptalden sonra durum cancelled olur; üyeye bildirim '
      've işlem kaydı yazılır', () async {
    final id = await valid();

    await repository.cancel(
      actor: owner,
      membershipId: id,
      reason: ' Üye taşındı ',
      now: now,
    );

    final data = await read(id);
    expect(data['status'], 'cancelled');
    expect(data['cancelReason'], 'Üye taşındı');
    expect(data['cancelledAt'], Timestamp.fromDate(now));
    final notification = (await all('notifications')).single;
    expect(notification['type'], 'membership_cancelled');
    expect(notification['body'], 'Neden: Üye taşındı');
    expect((await all('audit_logs')).single['action'], 'membership.cancelled');
    // İptal geri alınamaz; iptal edilmiş üyelik yeniden iptal edilemez.
    await expectLater(
      repository.cancel(
        actor: owner,
        membershipId: id,
        reason: 'Yeniden deneme',
        now: now,
      ),
      failsWith('Bu üyelik zaten sona ermiş.'),
    );
  });

  test('AC-6.12 dondurulmuş üyelik de iptal edilebilir', () async {
    final id = await seedMembership(
      firestore,
      memberId: 'u1',
      start: day(1, 1),
      end: day(2, 15, true),
      status: 'frozen',
      freezeStart: day(1, 10),
    );

    await repository.cancel(
      actor: owner,
      membershipId: id,
      reason: 'Üye istedi',
      now: now,
    );

    expect((await read(id))['status'], 'cancelled');
  });

  test(
    'AC-6.15 aynı üyeliğe 24 saat içinde ikinci hatırlatma gönderilemez',
    () async {
      // Bitişine 5 gün kalan üyelik.
      final id = await valid(end: day(1, 24, true));

      await repository.sendReminder(actor: owner, membershipId: id, now: now);
      await expectLater(
        repository.sendReminder(
          actor: owner,
          membershipId: id,
          now: now.add(const Duration(hours: 23, minutes: 59)),
        ),
        failsWith('Bu üyeye son 24 saat içinde hatırlatma gönderildi.'),
      );

      final notification = (await all('notifications')).single;
      expect(notification['type'], 'membership_expiring');
      expect(notification['title'], 'Üyeliğiniz bitmek üzere');
      expect(notification['body'], 'Üyeliğinizin bitmesine 5 gün kaldı.');
      expect((await read(id))['lastReminderAt'], Timestamp.fromDate(now));
      // Hatırlatma işlem kaydı oluşturmaz.
      expect(await all('audit_logs'), isEmpty);

      // 24 saat geçince yeniden gönderilebilir.
      await repository.sendReminder(
        actor: owner,
        membershipId: id,
        now: now.add(const Duration(hours: 24)),
      );
      expect(await all('notifications'), hasLength(2));
    },
  );

  test('AC-6.15 bitişine 7 günden fazla kalan ya da geçerli olmayan üyelik '
      'için hatırlatma gönderilemez', () async {
    final far = await valid();
    final ended = await valid(end: day(1, 15, true));
    const message =
        'Hatırlatma yalnızca bitişine 7 gün ya da az kalan üyelik için '
        'gönderilebilir.';

    await expectLater(
      repository.sendReminder(actor: owner, membershipId: far, now: now),
      failsWith(message),
    );
    await expectLater(
      repository.sendReminder(actor: owner, membershipId: ended, now: now),
      failsWith(message),
    );
    expect(await all('notifications'), isEmpty);
  });
}
