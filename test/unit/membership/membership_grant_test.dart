// P-6.4 – Üyelik verme ve yenileme (AC-6.6 – AC-6.8, AC-6.10)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/membership_package.dart';
import 'package:yenifit/repositories/membership_repository.dart';

import 'membership_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late MembershipRepository repository;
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
  const monthly = MembershipPackage(
    id: 'p1',
    gymId: 'g1',
    name: 'Aylık',
    durationDays: 30,
    price: 1500,
    isActive: true,
  );
  DateTime day(int month, int d, [bool end = false]) => end
      ? DateTime(2027, month, d, 23, 59, 59, 999)
      : DateTime(2027, month, d);

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = MembershipRepository(firestore);
  });

  Future<int> count(String collection) async =>
      (await firestore.collection(collection).get()).docs.length;
  Matcher failsWith(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );

  test('AC-6.8 "Ödeme al" açıkken dört kayıt yazılır: üyelik, ödeme, bildirim, '
      'işlem kaydı', () async {
    final id = await repository.grantMembership(
      actor: owner,
      member: member,
      package: monthly,
      startDate: DateTime(2027, 1, 20, 15, 45),
      now: now,
      payment: (amount: 1400, method: PaymentMethod.card, note: ' İndirimli '),
    );

    final membership = (await firestore.collection('memberships').doc(id).get())
        .data()!;
    expect(membership['gymId'], 'g1');
    expect(membership['memberId'], 'u1');
    expect(membership['memberName'], 'Ali Kaya');
    // Paketin adı, süresi ve fiyatı kopyalanır.
    expect(membership['packageId'], 'p1');
    expect(membership['packageName'], 'Aylık');
    expect(membership['durationDays'], 30);
    expect(membership['price'], 1500);
    expect(membership['startDate'], Timestamp.fromDate(day(1, 20)));
    expect(membership['endDate'], Timestamp.fromDate(day(2, 18, true)));
    expect(membership['status'], 'active');
    expect(membership['frozenDaysUsed'], 0);
    expect(membership['createdBy'], 'sahip1');

    final payment = (await firestore.collection('payments').get()).docs.single
        .data();
    expect(payment['membershipId'], id);
    expect(payment['type'], 'membership');
    expect(payment['amount'], 1400);
    expect(payment['method'], 'card');
    expect(payment['note'], 'İndirimli');
    expect(payment['status'], 'completed');
    expect(payment['createdBy'], 'sahip1');
    expect(payment['memberId'], 'u1');
    expect(payment['paidAt'], Timestamp.fromDate(now));

    final notification = (await firestore.collection('notifications').get())
        .docs
        .single
        .data();
    expect(notification['userId'], 'u1');
    expect(notification['type'], 'membership_granted');
    expect(notification['title'], 'Üyeliğiniz başladı');
    expect(
      notification['body'],
      'Aylık üyeliğiniz 18 Şubat 2027 tarihine kadar geçerli.',
    );
    expect(notification['relatedId'], id);

    final log = (await firestore.collection('audit_logs').get()).docs.single
        .data();
    expect(log['action'], 'membership.created');
    expect(log['targetId'], id);
    expect(log['gymId'], 'g1');
    expect(log['summary'], 'Ali Kaya üyesine üyelik verildi: Aylık');
  });

  test(
    'AC-6.8 "Ödeme al" kapalıyken ödeme kaydı olmadan üç kayıt yazılır',
    () async {
      await repository.grantMembership(
        actor: owner,
        member: member,
        package: monthly,
        startDate: day(1, 20),
        now: now,
      );

      expect(await count('memberships'), 1);
      expect(await count('payments'), 0);
      expect(await count('notifications'), 1);
      expect(await count('audit_logs'), 1);
    },
  );

  test(
    'AC-6.10 çakışan tarihle üyelik verilemez; hiçbir kayıt yazılmaz',
    () async {
      await seedMembership(
        firestore,
        memberId: 'u1',
        start: day(1, 1),
        end: day(1, 30, true),
      );

      await expectLater(
        repository.grantMembership(
          actor: owner,
          member: member,
          package: monthly,
          startDate: day(1, 25),
          now: now,
          payment: (amount: 1500, method: PaymentMethod.cash, note: null),
        ),
        failsWith('Üyenin bu tarihlerde zaten bir üyeliği var.'),
      );

      expect(await count('memberships'), 1);
      expect(await count('payments'), 0);
      expect(await count('notifications'), 0);
      expect(await count('audit_logs'), 0);
    },
  );

  test('AC-6.10 başka üyenin ve iptal edilmiş üyeliğin tarihleri çakışma '
      'sayılmaz', () async {
    await seedMembership(
      firestore,
      memberId: 'u2',
      start: day(1, 1),
      end: day(1, 30, true),
    );
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: day(1, 1),
      end: day(1, 30, true),
      status: 'cancelled',
    );

    await repository.grantMembership(
      actor: owner,
      member: member,
      package: monthly,
      startDate: day(1, 25),
      now: now,
    );

    expect(await count('memberships'), 3);
  });

  test('AC-6.6 yenilemede yeni üyelik mevcut bitişi izleyen gün başlar ve 30 '
      'gün sınırına takılmaz', () async {
    // Mevcut üyelik 60 gün sonra bitiyor.
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: day(1, 1),
      end: day(3, 21, true),
    );

    final id = await repository.grantMembership(
      actor: owner,
      member: member,
      package: monthly,
      // Yenilemede verilen başlangıç dikkate alınmaz.
      startDate: day(1, 20),
      now: now,
      isRenewal: true,
    );

    final renewed = (await firestore.collection('memberships').doc(id).get())
        .data()!;
    expect(renewed['startDate'], Timestamp.fromDate(day(3, 22)));
    expect(renewed['endDate'], Timestamp.fromDate(day(4, 20, true)));
    final log = (await firestore.collection('audit_logs').get()).docs.single
        .data();
    expect(log['summary'], 'Ali Kaya üyeliği yenilendi: Aylık');

    // İkinci yenileme, ileri tarihli üyeliğin ardına eklenir.
    final second = await repository.grantMembership(
      actor: owner,
      member: member,
      package: monthly,
      startDate: day(1, 20),
      now: now,
      isRenewal: true,
    );
    final data = (await firestore.collection('memberships').doc(second).get())
        .data()!;
    expect(data['startDate'], Timestamp.fromDate(day(4, 21)));
  });

  test(
    'AC-6.6 başlangıç tarihi geçmişte ya da 30 günden ileride olamaz',
    () async {
      Future<String> grant(DateTime start) => repository.grantMembership(
        actor: owner,
        member: member,
        package: monthly,
        startDate: start,
        now: now,
      );
      const message =
          'Başlangıç tarihi bugün ya da en fazla 30 gün sonrası olabilir.';

      await expectLater(grant(day(1, 19)), failsWith(message));
      await expectLater(grant(day(2, 20)), failsWith(message));
      expect(await count('memberships'), 0);
      // Sınır değerleri kabul edilir: bugün ve 30 gün sonrası.
      expect(MembershipUtils.isAllowedStartDate(day(1, 20), now), isTrue);
      expect(MembershipUtils.isAllowedStartDate(day(2, 19), now), isTrue);
      await grant(day(2, 19));
      expect(await count('memberships'), 1);
    },
  );

  test('AC-6.7 pasif paketle, başka salonun üyesine ya da sıfır tutarla '
      'üyelik verilemez', () async {
    await expectLater(
      repository.grantMembership(
        actor: owner,
        member: member,
        package: monthly.copyWith(isActive: false),
        startDate: day(1, 20),
        now: now,
      ),
      failsWith('Bu paket artık satışta değil.'),
    );
    await expectLater(
      repository.grantMembership(
        actor: owner,
        member: member.copyWith(gymId: 'g2'),
        package: monthly,
        startDate: day(1, 20),
        now: now,
      ),
      failsWith('Bu kullanıcı artık salonunuza bağlı değil.'),
    );
    await expectLater(
      repository.grantMembership(
        actor: owner,
        member: member,
        package: monthly,
        startDate: day(1, 20),
        now: now,
        payment: (amount: 0, method: PaymentMethod.cash, note: null),
      ),
      failsWith('Tutar sıfırdan büyük olmalıdır.'),
    );
    expect(await count('memberships'), 0);
  });
}
