// P-8.5 – Antrenörün randevu işlemleri (AC-8.10, AC-8.11, AC-8.14)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/appointment_repository.dart';

import 'appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late AppointmentRepository repository;
  final now = DateTime(2027, 1, 20, 8);
  final tomorrowTen = DateTime(2027, 1, 21, 10);

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = AppointmentRepository(firestore);
    await seedTrainerGym(firestore);
  });

  Future<Map<String, dynamic>> appointment(String id) async =>
      (await firestore.collection('appointments').doc(id).get()).data()!;
  Future<List<Map<String, dynamic>>> all(String collection) async => [
    for (final doc in (await firestore.collection(collection).get()).docs)
      doc.data(),
  ];
  Future<Set<String>> takenTomorrow() => repository
      .watchTakenSlotKeys(
        gymId: 'g1',
        trainerId: 't1',
        from: DateTime(2027, 1, 21),
        to: DateTime(2027, 1, 22),
      )
      .first;
  Matcher validation(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );

  test('AC-8.10 onay randevuyu approved yapar, öğrenci ilişkisini oluşturur ve '
      'üyeye bildirim gönderir', () async {
    final id = await seedAppointment(firestore, start: tomorrowTen);

    await repository.approve(actor: trainer, appointmentId: id, now: now);

    expect((await appointment(id))['status'], 'approved');
    final link =
        (await firestore.collection('trainer_clients').doc('t1_u1').get())
            .data()!;
    expect(link['gymId'], 'g1');
    expect(link['trainerId'], 't1');
    expect(link['trainerName'], 'Deniz Antrenör');
    expect(link['memberId'], 'u1');
    expect(link['memberName'], 'Ali Kaya');
    expect(link['status'], 'active');
    expect(link['source'], 'appointment');
    expect(link['sourceAppointmentId'], id);
    expect(link['startedAt'], Timestamp.fromDate(now));
    expect(link['createdBy'], 't1');
    final notification = (await all('notifications')).single;
    expect(notification['userId'], 'u1');
    expect(notification['type'], 'appointment_approved');
    expect(notification['title'], 'Randevunuz onaylandı');
    expect(
      notification['body'],
      'Deniz Antrenör ile 21 Ocak Per, 10:00 randevunuz onaylandı.',
    );
    // Onayda saat dolu kalır.
    expect(await takenTomorrow(), hasLength(1));
  });

  test('AC-8.10 sonlanmış ilişki onayla yeniden etkinleşir; etkin ilişkiye '
      'dokunulmaz', () async {
    final earlier = DateTime(2026, 11, 1);
    await firestore.collection('trainer_clients').doc('t1_u1').set({
      'gymId': 'g1',
      'trainerId': 't1',
      'memberId': 'u1',
      'status': 'ended',
      'source': 'assigned',
      'startedAt': Timestamp.fromDate(earlier),
      'endedAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'createdBy': 'sahip1',
    });
    final first = await seedAppointment(firestore, start: tomorrowTen);

    await repository.approve(actor: trainer, appointmentId: first, now: now);

    var link =
        (await firestore.collection('trainer_clients').doc('t1_u1').get())
            .data()!;
    expect(link['status'], 'active');
    expect(link['startedAt'], Timestamp.fromDate(now));
    expect(link.containsKey('endedAt'), isFalse);
    // İlişkinin nasıl kurulduğu bilgisi değişmez.
    expect(link['source'], 'assigned');

    final second = await seedAppointment(
      firestore,
      start: DateTime(2027, 1, 22, 10),
    );
    await repository.approve(
      actor: trainer,
      appointmentId: second,
      now: now.add(const Duration(hours: 5)),
    );
    link = (await firestore.collection('trainer_clients').doc('t1_u1').get())
        .data()!;
    expect(link['startedAt'], Timestamp.fromDate(now));
    expect(
      (await firestore.collection('trainer_clients').get()).docs,
      hasLength(1),
    );
  });

  test('AC-8.11 rette randevu rejected olur, kilit silinir ve saat yeniden boş '
      'görünür', () async {
    final id = await seedAppointment(firestore, start: tomorrowTen);
    expect(await takenTomorrow(), hasLength(1));

    await repository.reject(
      actor: trainer,
      appointmentId: id,
      responseNote: ' O saatte doluyum ',
    );

    final data = await appointment(id);
    expect(data['status'], 'rejected');
    expect(data['responseNote'], 'O saatte doluyum');
    expect(await takenTomorrow(), isEmpty);
    final notification = (await all('notifications')).single;
    expect(notification['type'], 'appointment_rejected');
    expect(
      notification['body'],
      'Deniz Antrenör, 21 Ocak Per, 10:00 talebinizi reddetti.',
    );
    // Reddedilen talep öğrenci ilişkisi kurmaz.
    expect(await all('trainer_clients'), isEmpty);
  });

  test('AC-8.11 antrenörün iptalinde neden zorunludur; kilit silinir ve üyeye '
      'nedeniyle bildirim gider', () async {
    final id = await seedAppointment(
      firestore,
      start: tomorrowTen,
      status: 'approved',
    );

    await expectLater(
      repository.cancelByTrainer(
        actor: trainer,
        appointmentId: id,
        reason: ' ',
      ),
      validation('İptal nedeni en az 5 karakter olmalıdır.'),
    );
    expect((await appointment(id))['status'], 'approved');

    await repository.cancelByTrainer(
      actor: trainer,
      appointmentId: id,
      reason: 'Hastalandım',
    );

    final data = await appointment(id);
    expect(data['status'], 'cancelled');
    expect(data['cancelledBy'], 't1');
    expect(data['cancelReason'], 'Hastalandım');
    expect(await takenTomorrow(), isEmpty);
    final notification = (await all('notifications')).single;
    expect(notification['userId'], 'u1');
    expect(notification['type'], 'appointment_cancelled');
    expect(
      notification['body'],
      '21 Ocak Per, 10:00 randevusu iptal edildi. Neden: Hastalandım',
    );
  });

  test('AC-8.14 tamamlandı ve gelmedi yalnızca başlangıç saati geçince '
      'işaretlenir; kilit silinmez', () async {
    final done = await seedAppointment(
      firestore,
      start: tomorrowTen,
      status: 'approved',
    );
    final absent = await seedAppointment(
      firestore,
      start: DateTime(2027, 1, 21, 11),
      status: 'approved',
      memberId: 'u2',
    );

    await expectLater(
      repository.markCompleted(appointmentId: done, now: now),
      validation('Randevu saati henüz gelmedi.'),
    );
    expect((await appointment(done))['status'], 'approved');

    final later = DateTime(2027, 1, 21, 12);
    await repository.markCompleted(appointmentId: done, now: later);
    await repository.markNoShow(appointmentId: absent, now: later);

    expect((await appointment(done))['status'], 'completed');
    expect((await appointment(absent))['status'], 'no_show');
    expect(await takenTomorrow(), hasLength(2));
    expect(await all('notifications'), isEmpty);
  });

  test('AC-8.14 durumu bu arada değişmiş randevuda işlem yapılmaz', () async {
    const message = 'Bu randevunun durumu değişti.';
    final cancelled = await seedAppointment(
      firestore,
      start: tomorrowTen,
      status: 'cancelled',
    );
    final pending = await seedAppointment(
      firestore,
      start: DateTime(2027, 1, 21, 11),
    );

    await expectLater(
      repository.approve(actor: trainer, appointmentId: cancelled, now: now),
      validation(message),
    );
    await expectLater(
      repository.reject(actor: trainer, appointmentId: cancelled),
      validation(message),
    );
    // Antrenör bekleyen talebi iptal edemez; reddeder.
    await expectLater(
      repository.cancelByTrainer(
        actor: trainer,
        appointmentId: pending,
        reason: 'Gelemeyeceğim',
      ),
      validation(message),
    );
    // Onaylanmamış randevu tamamlandı işaretlenemez.
    await expectLater(
      repository.markCompleted(
        appointmentId: pending,
        now: DateTime(2027, 1, 22),
      ),
      validation(message),
    );
    expect(await all('notifications'), isEmpty);
  });

  test('AC-8.11 başlangıcı geçmiş bekleyen talepler "Süresi içinde '
      'yanıtlanmadı" notuyla reddedilir', () async {
    final expired = await seedAppointment(
      firestore,
      start: DateTime(2027, 1, 19, 10),
    );
    final future = await seedAppointment(
      firestore,
      start: tomorrowTen,
      memberId: 'u2',
    );
    final approvedPast = await seedAppointment(
      firestore,
      start: DateTime(2027, 1, 19, 12),
      status: 'approved',
      memberId: 'u3',
    );
    final otherTrainer = await seedAppointment(
      firestore,
      start: DateTime(2027, 1, 19, 10),
      trainerId: 't2',
      memberId: 'u4',
    );

    final count = await repository.rejectExpiredRequests(
      actor: trainer,
      now: now,
    );

    expect(count, 1);
    final data = await appointment(expired);
    expect(data['status'], 'rejected');
    expect(data['responseNote'], 'Süresi içinde yanıtlanmadı');
    expect((await appointment(future))['status'], 'pending');
    expect((await appointment(approvedPast))['status'], 'approved');
    expect((await appointment(otherTrainer))['status'], 'pending');
    expect((await all('notifications')).single['type'], 'appointment_rejected');
    // Reddedilen talebin kilidi silinir; diğer üç kilit durur.
    expect(await all('appointment_slots'), hasLength(3));
  });

  test('AC-8.14 antrenörün randevuları talepler, yaklaşan, işaretlenmeyi '
      'bekleyen ve geçmiş olarak ayrılır', () async {
    await seedAppointment(firestore, id: 'talep', start: tomorrowTen);
    await seedAppointment(
      firestore,
      id: 'yaklasan',
      start: DateTime(2027, 1, 22, 9),
      status: 'approved',
    );
    await seedAppointment(
      firestore,
      id: 'bekleyen',
      start: DateTime(2027, 1, 19, 9),
      status: 'approved',
    );
    await seedAppointment(
      firestore,
      id: 'tamam',
      start: DateTime(2027, 1, 18, 9),
      status: 'completed',
    );
    await seedAppointment(
      firestore,
      id: 'iptal',
      start: DateTime(2027, 1, 23, 9),
      status: 'cancelled',
    );
    await seedAppointment(
      firestore,
      id: 'baskasi',
      start: tomorrowTen,
      trainerId: 't2',
    );

    final list = await repository.watchTrainerAppointments('t1').first;
    final agenda = SlotUtils.trainerAgenda(list, now);

    expect(list.map((a) => a.id), isNot(contains('baskasi')));
    expect(agenda.requests.map((a) => a.id).toList(), ['talep']);
    expect(agenda.upcoming.map((a) => a.id).toList(), ['yaklasan']);
    expect(agenda.awaitingOutcome.map((a) => a.id).toList(), ['bekleyen']);
    // Geçmiş: yeniden eskiye.
    expect(agenda.past.map((a) => a.id).toList(), ['iptal', 'tamam']);
    expect(agenda.past.map((a) => a.status).toSet(), {
      AppointmentStatus.cancelled,
      AppointmentStatus.completed,
    });
  });
}
