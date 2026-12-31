// P-8.7 – Öğrenci ilişkisi repository'si testleri (AC-8.15)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/trainer_profile.dart';
import 'package:yenifit/repositories/appointment_repository.dart';
import 'package:yenifit/repositories/trainer_client_repository.dart';

import 'appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late TrainerClientRepository repository;
  final now = DateTime(2027, 1, 20, 10);
  const profile = TrainerProfile(
    id: 't1',
    gymId: 'g1',
    userId: 't1',
    fullName: 'Deniz Antrenör',
    fullNameLower: 'deniz antrenör',
    specialties: [],
    experienceYears: 4,
    isAcceptingClients: true,
    isActive: true,
  );

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = TrainerClientRepository(firestore);
    await seedTrainerGym(firestore);
  });

  Future<Map<String, dynamic>> link(String id) async =>
      (await firestore.collection('trainer_clients').doc(id).get()).data()!;
  Matcher validation(String message) => throwsA(
    isA<ValidationFailure>().having((f) => f.message, 'mesaj', message),
  );

  test('AC-8.15 antrenörün etkin öğrencileri ada göre sıralı gelir; ilişki '
      'sonlandırılınca üye listeden kalkar', () async {
    await seedClientLink(firestore, memberId: 'u2', memberName: 'Zeynep Ak');
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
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

    var clients = await repository.watchTrainerClients('t1').first;
    expect(clients.map((c) => c.memberName).toList(), [
      'Ali Kaya',
      'Zeynep Ak',
    ]);

    await repository.endRelationship(linkId: 't1_u1', now: now);

    clients = await repository.watchTrainerClients('t1').first;
    expect(clients.map((c) => c.memberName).toList(), ['Zeynep Ak']);
    final data = await link('t1_u1');
    expect(data['status'], 'ended');
    expect(data['endedAt'], Timestamp.fromDate(now));
    // Kayıt silinmez; kim, ne zaman öğrenci olmuş bilgisi korunur.
    expect(data['memberId'], 'u1');
    expect(data['startedAt'], Timestamp.fromDate(DateTime(2027, 1, 5)));

    await expectLater(
      repository.endRelationship(linkId: 't1_u1', now: now),
      validation('Bu öğrenci ilişkisi zaten sonlanmış.'),
    );
  });

  test('AC-8.15 salon yöneticisi üyeyi antrenöre atar: ilişki "assigned" '
      'kaynağıyla oluşur', () async {
    await repository.assignClient(
      actor: owner,
      trainer: profile,
      member: memberAli,
      now: now,
    );

    final data = await link('t1_u1');
    expect(data['gymId'], 'g1');
    expect(data['trainerId'], 't1');
    expect(data['trainerName'], 'Deniz Antrenör');
    expect(data['memberId'], 'u1');
    expect(data['memberName'], 'Ali Kaya');
    expect(data['status'], 'active');
    expect(data['source'], 'assigned');
    expect(data['startedAt'], Timestamp.fromDate(now));
    expect(data['createdBy'], 'sahip1');
    expect(data.containsKey('sourceAppointmentId'), isFalse);

    await expectLater(
      repository.assignClient(
        actor: owner,
        trainer: profile,
        member: memberAli,
        now: now,
      ),
      validation('Bu üye zaten bu antrenörün öğrencisi.'),
    );
  });

  test('AC-8.15 sonlanmış ilişki atamayla yeniden etkinleşir', () async {
    await seedClientLink(
      firestore,
      memberId: 'u1',
      memberName: 'Ali Kaya',
      status: 'ended',
    );
    await firestore.collection('trainer_clients').doc('t1_u1').update({
      'endedAt': Timestamp.fromDate(DateTime(2027, 1, 10)),
    });

    await repository.assignClient(
      actor: owner,
      trainer: profile,
      member: memberAli,
      now: now,
    );

    final data = await link('t1_u1');
    expect(data['status'], 'active');
    expect(data['startedAt'], Timestamp.fromDate(now));
    expect(data.containsKey('endedAt'), isFalse);
    expect(
      (await firestore.collection('trainer_clients').get()).docs,
      hasLength(1),
    );
  });

  test('AC-8.15 başka salonun üyesi, üye olmayan kullanıcı ya da başka salonun '
      'antrenörü atanamaz', () async {
    const message =
        'Yalnızca kendi salonunuzdaki bir üyeyi öğrenci olarak atayabilirsiniz.';
    const otherGymTrainer = TrainerProfile(
      id: 't9',
      gymId: 'g2',
      userId: 't9',
      fullName: 'Öteki',
      fullNameLower: 'öteki',
      specialties: [],
      experienceYears: 1,
      isAcceptingClients: true,
      isActive: true,
    );

    await expectLater(
      repository.assignClient(
        actor: owner,
        trainer: profile,
        member: memberAli.copyWith(gymId: 'g2'),
        now: now,
      ),
      validation(message),
    );
    await expectLater(
      repository.assignClient(
        actor: owner,
        trainer: profile,
        member: memberAli.copyWith(role: UserRole.trainer),
        now: now,
      ),
      validation(message),
    );
    await expectLater(
      repository.assignClient(
        actor: owner,
        trainer: otherGymTrainer,
        member: memberAli,
        now: now,
      ),
      validation(message),
    );
    expect((await firestore.collection('trainer_clients').get()).docs, isEmpty);
  });

  test('AC-8.15 salonun görünümü, ilişki kaydı ve öğrencilerin ada göre '
      'aranması', () async {
    await seedClientLink(firestore, memberId: 'u2', memberName: 'Zeynep Ak');
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    await seedClientLink(
      firestore,
      memberId: 'u3',
      memberName: 'Öteki Salon',
      gymId: 'g2',
    );

    final forGym = await repository
        .watchGymTrainerClients(gymId: 'g1', trainerId: 't1')
        .first;
    expect(forGym.map((c) => c.memberName).toList(), ['Ali Kaya', 'Zeynep Ak']);

    expect(
      (await repository.watchLink(trainerId: 't1', memberId: 'u1').first)!
          .memberName,
      'Ali Kaya',
    );
    expect(
      await repository.watchLink(trainerId: 't1', memberId: 'yok').first,
      isNull,
    );

    expect(
      TrainerFilters.clients(
        forGym,
        search: 'ZEY',
      ).map((c) => c.memberName).toList(),
      ['Zeynep Ak'],
    );
    expect(TrainerFilters.clients(forGym, search: 'kaya'), hasLength(1));
    expect(TrainerFilters.clients(forGym), hasLength(2));
  });

  test(
    'AC-8.15 antrenörün bir öğrencisiyle randevuları yeniden eskiye gelir',
    () async {
      await seedAppointment(
        firestore,
        id: 'eski',
        start: DateTime(2027, 1, 10, 9),
        status: 'completed',
      );
      await seedAppointment(
        firestore,
        id: 'yeni',
        start: DateTime(2027, 1, 25, 9),
        status: 'approved',
      );
      await seedAppointment(
        firestore,
        id: 'baskaUye',
        start: DateTime(2027, 1, 12, 9),
        memberId: 'u2',
      );
      await seedAppointment(
        firestore,
        id: 'baskaAntrenor',
        start: DateTime(2027, 1, 13, 9),
        trainerId: 't2',
      );

      final list = await AppointmentRepository(firestore)
          .watchAppointmentsBetween(trainerId: 't1', memberId: 'u1')
          .first;

      expect(list.map((a) => a.id).toList(), ['yeni', 'eski']);
    },
  );
}
