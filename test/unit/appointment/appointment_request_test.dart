// P-8.4 – Randevu talebi ve çift randevu kilidi (AC-8.7, AC-8.8)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/trainer_profile.dart';
import 'package:yenifit/repositories/appointment_repository.dart';

import 'appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late AppointmentRepository repository;
  final now = DateTime(2027, 1, 20, 8);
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
  TimeSlot slotAt(DateTime start) => (
    startAt: start,
    endAt: start.add(const Duration(hours: 1)),
    slotKey: SlotUtils.slotKeyFor(start),
  );
  final tenTomorrow = slotAt(DateTime(2027, 1, 21, 10));

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = AppointmentRepository(firestore);
    await seedTrainerGym(firestore);
    // 1–30 Ocak arası geçerli üyelik.
    await seedMembership(
      firestore,
      id: 'm1',
      memberId: 'u1',
      start: DateTime(2027, 1, 1),
      end: DateTime(2027, 1, 30, 23, 59, 59, 999),
    );
  });

  Future<int> count(String collection) async =>
      (await firestore.collection(collection).get()).docs.length;
  Future<String> request({
    AppUser member = memberAli,
    TrainerProfile trainer = profile,
    TimeSlot? slot,
    String? note,
    bool isModuleOpen = true,
  }) => repository.requestAppointment(
    member: member,
    trainer: trainer,
    slot: slot ?? tenTomorrow,
    memberNote: note,
    isModuleOpen: isModuleOpen,
    now: now,
  );
  Matcher validation(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );

  test('AC-8.7 talep toplu yazması üç kaydı birlikte yazar: randevu, kilit ve '
      'bildirim', () async {
    final id = await request(note: ' İlk dersim ');

    final appointment =
        (await firestore.collection('appointments').doc(id).get()).data()!;
    expect(appointment['gymId'], 'g1');
    expect(appointment['trainerId'], 't1');
    expect(appointment['trainerName'], 'Deniz Antrenör');
    expect(appointment['memberId'], 'u1');
    expect(appointment['memberName'], 'Ali Kaya');
    expect(appointment['membershipId'], 'm1');
    expect(
      appointment['startAt'],
      Timestamp.fromDate(DateTime(2027, 1, 21, 10)),
    );
    expect(appointment['endAt'], Timestamp.fromDate(DateTime(2027, 1, 21, 11)));
    expect(appointment['slotKey'], tenTomorrow.slotKey);
    expect(appointment['status'], 'pending');
    expect(appointment['memberNote'], 'İlk dersim');

    // Kilidin kimliği {trainerId}_{slotKey} biçimindedir.
    final lock =
        (await firestore
                .collection('appointment_slots')
                .doc('t1_${tenTomorrow.slotKey}')
                .get())
            .data()!;
    expect(lock['gymId'], 'g1');
    expect(lock['trainerId'], 't1');
    expect(lock['memberId'], 'u1');
    expect(lock['appointmentId'], id);
    expect(lock['slotKey'], tenTomorrow.slotKey);
    expect(lock['startAt'], Timestamp.fromDate(DateTime(2027, 1, 21, 10)));

    final notification = (await firestore.collection('notifications').get())
        .docs
        .single
        .data();
    expect(notification['userId'], 't1');
    expect(notification['type'], 'appointment_requested');
    expect(notification['title'], 'Yeni randevu talebi');
    expect(
      notification['body'],
      'Ali Kaya, 21 Ocak Per, 10:00 için randevu istedi.',
    );
    expect(notification['createdBy'], 'u1');
    expect(notification['relatedId'], id);
  });

  test('AC-8.8 kilit kaydı varken ikinci talep "Bu saat az önce doldu…" '
      'hatası verir; hiçbir kayıt yazılmaz', () async {
    await request();
    await seedMember(firestore, 'u2', 'Burak Öz');
    await seedMembership(
      firestore,
      memberId: 'u2',
      start: DateTime(2027, 1, 1),
      end: DateTime(2027, 1, 30, 23, 59, 59, 999),
    );
    const burak = AppUser(
      id: 'u2',
      email: 'u2@ornek.com',
      fullName: 'Burak Öz',
      fullNameLower: 'burak öz',
      role: UserRole.member,
      gymId: 'g1',
      isActive: true,
    );

    await expectLater(
      request(member: burak),
      throwsA(
        isA<ConflictFailure>().having(
          (f) => f.message,
          'mesaj',
          'Bu saat az önce doldu. Lütfen başka bir saat seçin.',
        ),
      ),
    );

    expect(await count('appointments'), 1);
    expect(await count('appointment_slots'), 1);
    expect(await count('notifications'), 1);
    // Başka bir saat aynı antrenörden alınabilir.
    await request(member: burak, slot: slotAt(DateTime(2027, 1, 21, 11)));
    expect(await count('appointments'), 2);
  });

  test('AC-8.7 geçerli üyeliği olmayan ya da üyeliği randevu gününden önce '
      'biten üye randevu isteyemez', () async {
    // Üyelik 30 Ocak'ta bitiyor; 31 Ocak için istenemez.
    await expectLater(
      request(slot: slotAt(DateTime(2027, 1, 31, 10))),
      validation('Üyeliğiniz bu tarihten önce bitiyor.'),
    );
    // Üyeliğin son günü için istenebilir.
    await request(slot: slotAt(DateTime(2027, 1, 30, 10)));

    await firestore.collection('memberships').doc('m1').update({
      'status': 'frozen',
    });
    await expectLater(
      request(slot: slotAt(DateTime(2027, 1, 22, 10))),
      validation('Randevu isteyebilmek için geçerli bir üyeliğiniz olmalı.'),
    );
    expect(await count('appointments'), 1);
  });

  test('AC-8.7 yeni öğrenci almayan antrenörden yalnızca etkin öğrencisi '
      'randevu isteyebilir', () async {
    final closed = TrainerProfile(
      id: profile.id,
      gymId: profile.gymId,
      userId: profile.userId,
      fullName: profile.fullName,
      fullNameLower: profile.fullNameLower,
      specialties: profile.specialties,
      experienceYears: profile.experienceYears,
      isAcceptingClients: false,
      isActive: true,
    );

    await expectLater(
      request(trainer: closed),
      validation('Bu antrenör şu anda yeni öğrenci kabul etmiyor.'),
    );

    await firestore.collection('trainer_clients').doc('t1_u1').set({
      'gymId': 'g1',
      'trainerId': 't1',
      'memberId': 'u1',
      'status': 'ended',
    });
    await expectLater(
      request(trainer: closed),
      validation('Bu antrenör şu anda yeni öğrenci kabul etmiyor.'),
    );

    await firestore.collection('trainer_clients').doc('t1_u1').update({
      'status': 'active',
    });
    await request(trainer: closed);
    expect(await count('appointments'), 1);
  });

  test('AC-8.7 üye aynı saate iki randevu isteyemez; en fazla 5 açık randevusu '
      'olabilir', () async {
    await seedTrainerProfile(firestore, 't2', 'İkinci Antrenör');
    const second = TrainerProfile(
      id: 't2',
      gymId: 'g1',
      userId: 't2',
      fullName: 'İkinci Antrenör',
      fullNameLower: 'ikinci antrenör',
      specialties: [],
      experienceYears: 1,
      isAcceptingClients: true,
      isActive: true,
    );
    await request();

    // Aynı saatte başka antrenörle de olmaz.
    await expectLater(
      request(trainer: second),
      validation('Bu saatte başka bir randevunuz var.'),
    );

    for (final hour in [11, 12, 13, 14]) {
      await request(slot: slotAt(DateTime(2027, 1, 21, hour)));
    }
    expect(await count('appointments'), 5);
    await expectLater(
      request(slot: slotAt(DateTime(2027, 1, 21, 15))),
      validation('En fazla 5 açık randevunuz olabilir.'),
    );

    // İptal edilen randevu açık sayılmaz; yeni talep verilebilir.
    final first = (await firestore.collection('appointments').get()).docs.first;
    await first.reference.update({'status': 'cancelled'});
    await request(slot: slotAt(DateTime(2027, 1, 21, 15)));
    expect(await count('appointments'), 6);
  });

  test('AC-8.7 geçmiş saat, 14 günlük aralığın dışı, kapalı modül ve başka '
      'salonun antrenörü için talep reddedilir', () async {
    const unavailable =
        'Bu saat için randevu istenemiyor. Lütfen başka bir saat seçin.';

    await expectLater(
      request(slot: slotAt(DateTime(2027, 1, 20, 7))),
      validation(unavailable),
    );
    await expectLater(request(slot: slotAt(now)), validation(unavailable));
    await expectLater(
      request(slot: slotAt(DateTime(2027, 2, 3, 10))),
      validation(unavailable),
    );
    await expectLater(
      request(isModuleOpen: false),
      validation('Bu salonda PT randevusu alınamıyor.'),
    );
    await expectLater(
      request(member: memberAli.copyWith(gymId: 'g2')),
      validation('Bu antrenörden randevu alınamıyor.'),
    );
    expect(await count('appointments'), 0);
    expect(await count('appointment_slots'), 0);
    expect(await count('notifications'), 0);
  });
}
