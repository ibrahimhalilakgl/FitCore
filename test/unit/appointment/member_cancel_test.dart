// P-8.6 – Üyenin randevu iptali (AC-8.5, AC-8.11, AC-8.13)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/repositories/appointment_repository.dart';

import 'appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late AppointmentRepository repository;
  final start = DateTime(2027, 1, 21, 10);
  DateTime before(int hours) => start.subtract(Duration(hours: hours));

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = AppointmentRepository(firestore);
    await seedTrainerGym(firestore);
  });

  Future<Map<String, dynamic>> appointment(String id) async =>
      (await firestore.collection('appointments').doc(id).get()).data()!;
  Future<int> count(String collection) async =>
      (await firestore.collection(collection).get()).docs.length;
  Future<void> cancel(String id, {required DateTime now, String? reason}) =>
      repository.cancelByMember(
        actor: memberAli,
        appointmentId: id,
        cancelHours: 12,
        now: now,
        reason: reason,
      );
  Matcher validation(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );

  test('AC-8.11 üye iptal süresi içinde iptal eder: randevu cancelled olur, '
      'kilit silinir, antrenöre bildirim gider', () async {
    final id = await seedAppointment(
      firestore,
      start: start,
      status: 'approved',
    );

    await cancel(id, now: before(13), reason: ' İşim çıktı ');

    final data = await appointment(id);
    expect(data['status'], 'cancelled');
    expect(data['cancelledBy'], 'u1');
    expect(data['cancelReason'], 'İşim çıktı');
    expect(await count('appointment_slots'), 0);
    final notification = (await firestore.collection('notifications').get())
        .docs
        .single
        .data();
    expect(notification['userId'], 't1');
    expect(notification['type'], 'appointment_cancelled');
    expect(notification['title'], 'Randevu iptal edildi');
    expect(
      notification['body'],
      '21 Ocak Per, 10:00 randevusu iptal edildi. Neden: İşim çıktı',
    );
    expect(notification['createdBy'], 'u1');
  });

  test('AC-8.11 üyenin iptalinde neden isteğe bağlıdır; bekleyen talep de '
      'iptal edilebilir', () async {
    final id = await seedAppointment(firestore, start: start);

    await cancel(id, now: before(48));

    final data = await appointment(id);
    expect(data['status'], 'cancelled');
    expect(data.containsKey('cancelReason'), isFalse);
    final notification = (await firestore.collection('notifications').get())
        .docs
        .single
        .data();
    expect(notification['body'], '21 Ocak Per, 10:00 randevusu iptal edildi.');
  });

  test('AC-8.13 iptal süresi geçtikten sonra üye iptal edemez', () async {
    final id = await seedAppointment(
      firestore,
      start: start,
      status: 'approved',
    );
    const message = 'Randevuya 12 saatten az kaldığı için iptal edilemiyor.';

    await expectLater(cancel(id, now: before(11)), validation(message));
    await expectLater(cancel(id, now: before(12)), validation(message));

    expect((await appointment(id))['status'], 'approved');
    expect(await count('appointment_slots'), 1);
    expect(await count('notifications'), 0);
  });

  test('AC-8.13 sonuçlanmış randevu iptal edilemez; 200 karakterden uzun '
      'neden kabul edilmez', () async {
    final done = await seedAppointment(
      firestore,
      start: start,
      status: 'completed',
    );
    final open = await seedAppointment(
      firestore,
      start: DateTime(2027, 1, 22, 10),
      status: 'approved',
    );

    await expectLater(
      cancel(done, now: before(48)),
      validation('Bu randevunun durumu değişti.'),
    );
    await expectLater(
      cancel(open, now: before(48), reason: 'a' * 201),
      validation('En fazla 200 karakter girebilirsiniz.'),
    );
    expect((await appointment(open))['status'], 'approved');
  });

  test(
    'AC-8.13 üyenin randevuları yaklaşan ve geçmiş olarak ayrılır',
    () async {
      final now = DateTime(2027, 1, 20, 8);
      await seedAppointment(
        firestore,
        id: 'bekleyen',
        start: DateTime(2027, 1, 22, 10),
      );
      await seedAppointment(
        firestore,
        id: 'onayli',
        start: start,
        status: 'approved',
      );
      await seedAppointment(
        firestore,
        id: 'iptal',
        start: DateTime(2027, 1, 23, 10),
        status: 'cancelled',
      );
      await seedAppointment(
        firestore,
        id: 'tamam',
        start: DateTime(2027, 1, 15, 10),
        status: 'completed',
      );
      await seedAppointment(
        firestore,
        id: 'gecmisOnayli',
        start: DateTime(2027, 1, 19, 10),
        status: 'approved',
      );
      await seedAppointment(
        firestore,
        id: 'baskasi',
        start: start,
        memberId: 'u2',
      );

      final list = await repository.watchMemberAppointments('u1').first;
      final agenda = SlotUtils.memberAgenda(list, now);

      expect(list.map((a) => a.id), isNot(contains('baskasi')));
      // Yaklaşan: en yakını üstte.
      expect(agenda.upcoming.map((a) => a.id).toList(), ['onayli', 'bekleyen']);
      // Geçmiş: yeniden eskiye; iptal edilen ve saati geçmiş onaylı da burada.
      expect(agenda.past.map((a) => a.id).toList(), [
        'iptal',
        'gecmisOnayli',
        'tamam',
      ]);
    },
  );
}
