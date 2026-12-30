// P-6.6 – Ödeme repository'si testleri (AC-6.13)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/payment_repository.dart';

import 'membership_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late PaymentRepository repository;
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

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = PaymentRepository(firestore);
  });

  Matcher failsWith(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );
  Future<void> add(double amount, {DateTime? at, AppUser who = member}) =>
      repository.addPayment(
        actor: owner,
        member: who,
        type: PaymentType.pt,
        amount: amount,
        method: PaymentMethod.cash,
        note: '  ',
        now: at ?? now,
      );

  test('AC-6.13 üyelikten bağımsız ödeme kaydedilir', () async {
    await repository.addPayment(
      actor: owner,
      member: member,
      type: PaymentType.pt,
      amount: 750.5,
      method: PaymentMethod.transfer,
      note: ' 5 derslik paket ',
      now: now,
    );

    final data = (await firestore.collection('payments').get()).docs.single
        .data();
    expect(data['gymId'], 'g1');
    expect(data['memberId'], 'u1');
    expect(data['memberName'], 'Ali Kaya');
    expect(data['type'], 'pt');
    expect(data['amount'], 750.5);
    expect(data['method'], 'transfer');
    expect(data['note'], '5 derslik paket');
    expect(data['status'], 'completed');
    expect(data['createdBy'], 'sahip1');
    expect(data['paidAt'], Timestamp.fromDate(now));
    expect(data.containsKey('membershipId'), isFalse);
  });

  test('AC-6.13 tutar sıfır ya da eksi olamaz; başka salonun üyesine ödeme '
      'kaydedilemez', () async {
    await expectLater(add(0), failsWith('Tutar sıfırdan büyük olmalıdır.'));
    await expectLater(add(-10), failsWith('Tutar sıfırdan büyük olmalıdır.'));
    await expectLater(
      add(100, who: member.copyWith(gymId: 'g2')),
      failsWith('Bu kullanıcı artık salonunuza bağlı değil.'),
    );
    expect((await firestore.collection('payments').get()).docs, isEmpty);
  });

  test('AC-6.13 iptal edilen ödeme silinmez ve tutarı değişmez; yalnızca '
      'durum, neden ve iptal zamanı yazılır', () async {
    await add(500);
    final before = (await firestore.collection('payments').get()).docs.single;
    final payment =
        (await repository
                .watchMemberPayments(memberId: 'u1', gymId: 'g1')
                .first)
            .single;
    final later = now.add(const Duration(hours: 2));

    await repository.voidPayment(
      actor: owner,
      payment: payment,
      reason: ' Yanlış tutar girildi ',
      now: later,
    );

    final after = (await firestore.collection('payments').get()).docs.single
        .data();
    expect(after['status'], 'voided');
    expect(after['voidReason'], 'Yanlış tutar girildi');
    expect(after['voidedAt'], Timestamp.fromDate(later));
    // Değişen alanlar yalnızca bu üçüdür (Security Rules da bunu zorunlu tutar).
    final changed = {
      for (final key in {...before.data().keys, ...after.keys})
        if (before.data()[key] != after[key]) key,
    };
    expect(changed, {'status', 'voidReason', 'voidedAt'});
    expect(after['amount'], 500);

    final log = (await firestore.collection('audit_logs').get()).docs.single
        .data();
    expect(log['action'], 'payment.voided');
    expect(log['targetId'], payment.id);
    expect(log['summary'], 'Ali Kaya ödemesi iptal edildi: 500,00 ₺');
  });

  test('AC-6.13 ödeme nedensiz iptal edilemez; iptal edilmiş ödeme yeniden '
      'iptal edilemez', () async {
    await add(500);
    final payment =
        (await repository
                .watchMemberPayments(memberId: 'u1', gymId: 'g1')
                .first)
            .single;

    await expectLater(
      repository.voidPayment(
        actor: owner,
        payment: payment,
        reason: 'yok',
        now: now,
      ),
      failsWith('İptal nedeni en az 5 karakter olmalıdır.'),
    );
    expect((await firestore.collection('audit_logs').get()).docs, isEmpty);

    await repository.voidPayment(
      actor: owner,
      payment: payment,
      reason: 'Hatalı kayıt',
      now: now,
    );
    await expectLater(
      repository.voidPayment(
        actor: owner,
        payment: payment,
        reason: 'Hatalı kayıt',
        now: now,
      ),
      failsWith('Bu ödeme zaten iptal edilmiş.'),
    );
    expect((await firestore.collection('audit_logs').get()).docs, hasLength(1));
  });

  test('AC-6.13 üyenin ödemeleri yeniden eskiye sıralanır; başka üyenin ve '
      'başka salonun ödemesi gelmez', () async {
    await add(100, at: DateTime(2027, 1, 5));
    await add(300, at: DateTime(2027, 1, 18));
    await add(200, at: DateTime(2027, 1, 10));
    await add(999);
    await firestore.collection('payments').add({
      'gymId': 'g1',
      'memberId': 'u2',
      'amount': 50,
      'paidAt': Timestamp.fromDate(now),
      'status': 'completed',
    });
    await firestore.collection('payments').add({
      'gymId': 'g2',
      'memberId': 'u1',
      'amount': 60,
      'paidAt': Timestamp.fromDate(now),
      'status': 'completed',
    });

    final forOwner = await repository
        .watchMemberPayments(memberId: 'u1', gymId: 'g1')
        .first;
    final forMember = await repository
        .watchMemberPayments(memberId: 'u1')
        .first;

    expect(forOwner.map((p) => p.amount).toList(), [999, 300, 200, 100]);
    // Üyenin kendi görünümü salonla sınırlı değildir; yine yeniden eskiye.
    expect(forMember.map((p) => p.amount).toList(), [999, 60, 300, 200, 100]);
  });

  test('AC-6.13 salonun tarih aralığındaki ödemeleri: başlangıç dahil, bitiş '
      'hariç', () async {
    await add(100, at: DateTime(2026, 12, 31, 23, 59));
    await add(200, at: DateTime(2027, 1, 1));
    await add(300, at: DateTime(2027, 1, 31, 23, 59));
    await add(400, at: DateTime(2027, 2, 1));

    final january = await repository.fetchGymPayments(
      gymId: 'g1',
      from: DateTime(2027, 1, 1),
      to: DateTime(2027, 2, 1),
    );

    expect(january.map((p) => p.amount).toList(), [300, 200]);
  });
}
