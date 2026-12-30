// P-4.4 – Antrenör atama ve çıkarma testleri (AC-4.11, AC-4.12, AC-4.13)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/trainer_profile_repository.dart';
import 'package:yenifit/repositories/user_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late TrainerProfileRepository repository;
  late UserRepository users;
  const owner = AppUser(
    id: 'sahip1',
    email: 'sahip@ornek.com',
    fullName: 'Salon Sahibi',
    fullNameLower: 'salon sahibi',
    role: UserRole.gymOwner,
    gymId: 'salon1',
    isActive: true,
  );

  Future<void> addUser(
    String id,
    String name,
    String role, {
    String? gymId = 'salon1',
    bool isActive = true,
  }) {
    return firestore.collection('users').doc(id).set({
      'email': '$id@ornek.com',
      'fullName': name,
      'fullNameLower': name.toLowerCase(),
      'role': role,
      'gymId': ?gymId,
      'isActive': isActive,
    });
  }

  Future<AppUser> user(String id) async => (await users.watchUser(id).first)!;
  Future<Map<String, dynamic>?> doc(String collection, String id) async =>
      (await firestore.collection(collection).doc(id).get()).data();

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = TrainerProfileRepository(firestore);
    users = UserRepository(firestore);
    await addUser('uye1', 'ayşe kaya', 'member');
    await addUser('uye2', 'burak öz', 'member');
    await addUser('baska', 'cem dış', 'member', gymId: 'salon2');
  });

  test('AC-4.11 antrenör atama dört kaydı birlikte yazar', () async {
    await repository.assignTrainer(actor: owner, user: await user('uye1'));

    expect((await doc('users', 'uye1'))!['role'], 'trainer');
    final profile = (await doc('trainer_profiles', 'uye1'))!;
    expect(profile['gymId'], 'salon1');
    expect(profile['userId'], 'uye1');
    expect(profile['fullName'], 'ayşe kaya');
    expect(profile['isActive'], isTrue);
    expect(profile['isAcceptingClients'], isTrue);
    expect(profile['specialties'], isEmpty);
    final notifications = await firestore.collection('notifications').get();
    expect(notifications.docs, hasLength(1));
    expect(notifications.docs.single.data()['userId'], 'uye1');
    expect(notifications.docs.single.data()['type'], 'trainer_assigned');
    expect(
      notifications.docs.single.data()['title'],
      'Antrenör olarak atandınız',
    );
    expect(notifications.docs.single.data()['createdBy'], 'sahip1');
    final logs = await firestore.collection('audit_logs').get();
    expect(logs.docs, hasLength(1));
    expect(logs.docs.single.data()['action'], 'trainer.assigned');
    expect(logs.docs.single.data()['gymId'], 'salon1');
    expect(logs.docs.single.data()['summary'], 'ayşe kaya antrenör yapıldı');
  });

  test('AC-4.11 atama yalnızca kendi salonundaki üye için yapılır', () async {
    await expectLater(
      repository.assignTrainer(actor: owner, user: await user('baska')),
      throwsA(isA<ValidationFailure>()),
    );
    await repository.assignTrainer(actor: owner, user: await user('uye1'));
    // Zaten antrenör olan kullanıcı yeniden atanamaz.
    await expectLater(
      repository.assignTrainer(actor: owner, user: await user('uye1')),
      throwsA(isA<ValidationFailure>()),
    );

    expect((await doc('users', 'baska'))!['role'], 'member');
    expect((await firestore.collection('audit_logs').get()).docs, hasLength(1));
  });

  test('AC-4.12 yaklaşan randevusu olan antrenör çıkarılamaz', () async {
    await repository.assignTrainer(actor: owner, user: await user('uye1'));
    await firestore.collection('appointments').doc('r1').set({
      'gymId': 'salon1',
      'trainerId': 'uye1',
      'memberId': 'uye2',
      'startAt': Timestamp.fromDate(
        DateTime.now().add(const Duration(days: 2)),
      ),
      'status': 'approved',
    });

    await expectLater(
      repository.removeTrainer(actor: owner, trainer: await user('uye1')),
      throwsA(
        isA<ValidationFailure>().having(
          (failure) => failure.message,
          'mesaj',
          'Önce antrenörün yaklaşan randevuları iptal edilmelidir.',
        ),
      ),
    );

    expect((await doc('users', 'uye1'))!['role'], 'trainer');
    expect((await doc('trainer_profiles', 'uye1'))!['isActive'], isTrue);
  });

  test('AC-4.13 randevusu olmayan antrenör çıkarılınca rol üye olur, profil '
      'pasifleşir, öğrenci ilişkileri sonlanır', () async {
    await repository.assignTrainer(actor: owner, user: await user('uye1'));
    // Geçmiş ve iptal edilmiş randevular engel değildir.
    await firestore.collection('appointments').doc('gecmis').set({
      'gymId': 'salon1',
      'trainerId': 'uye1',
      'startAt': Timestamp.fromDate(
        DateTime.now().subtract(const Duration(days: 2)),
      ),
      'status': 'approved',
    });
    await firestore.collection('appointments').doc('iptal').set({
      'gymId': 'salon1',
      'trainerId': 'uye1',
      'startAt': Timestamp.fromDate(
        DateTime.now().add(const Duration(days: 2)),
      ),
      'status': 'cancelled',
    });
    for (final entry in {'uye1_uye2': 'active', 'uye1_eski': 'ended'}.entries) {
      await firestore.collection('trainer_clients').doc(entry.key).set({
        'gymId': 'salon1',
        'trainerId': 'uye1',
        'memberId': entry.key.split('_').last,
        'status': entry.value,
      });
    }

    await repository.removeTrainer(actor: owner, trainer: await user('uye1'));

    expect((await doc('users', 'uye1'))!['role'], 'member');
    expect((await doc('trainer_profiles', 'uye1'))!['isActive'], isFalse);
    final link = (await doc('trainer_clients', 'uye1_uye2'))!;
    expect(link['status'], 'ended');
    expect(link['endedAt'], isNotNull);
    expect(
      (await doc('trainer_clients', 'uye1_eski'))!.containsKey('endedAt'),
      isFalse,
    );
    final logs = await firestore.collection('audit_logs').get();
    expect(logs.docs.map((d) => d.data()['action']).toSet(), {
      'trainer.assigned',
      'trainer.removed',
    });

    // Yeniden atama eski profili etkinleştirir; ikinci profil oluşmaz.
    await repository.assignTrainer(actor: owner, user: await user('uye1'));
    expect((await doc('trainer_profiles', 'uye1'))!['isActive'], isTrue);
    expect(
      (await firestore.collection('trainer_profiles').get()).docs,
      hasLength(1),
    );
  });

  test('AC-4.13 platform yöneticisinin antrenörü üyeye çevirmesi rol '
      'değişikliği olarak kaydedilir', () async {
    const admin = AppUser(
      id: 'admin1',
      email: 'admin@ornek.com',
      fullName: 'Platform Yöneticisi',
      fullNameLower: 'platform yöneticisi',
      role: UserRole.superAdmin,
      isActive: true,
    );
    await repository.assignTrainer(actor: owner, user: await user('uye1'));

    await repository.removeTrainer(
      actor: admin,
      trainer: await user('uye1'),
      byPlatformAdmin: true,
    );

    expect((await doc('users', 'uye1'))!['role'], 'member');
    final logs = await firestore.collection('audit_logs').get();
    final last = logs.docs
        .map((d) => d.data())
        .firstWhere((data) => data['action'] == 'user.role_changed');
    expect(last['summary'], 'ayşe kaya: Antrenör → Üye');
    expect(last['actorId'], 'admin1');
  });

  test(
    'AC-4.11 salonun antrenörleri ve antrenör yapılabilecek üyeleri listelenir',
    () async {
      await addUser('pasif', 'ayten pasif', 'member', isActive: false);
      await repository.assignTrainer(actor: owner, user: await user('uye1'));

      final trainers = await repository.watchGymTrainers('salon1').first;
      expect(trainers.map((t) => t.id).toList(), ['uye1']);
      expect(await repository.watchGymTrainers('salon2').first, isEmpty);

      final members = await repository.searchGymMembers(gymId: 'salon1');
      expect(members.map((m) => m.id).toList(), ['uye2']);
      final byName = await repository.searchGymMembers(
        gymId: 'salon1',
        search: 'Bur',
      );
      expect(byName.map((m) => m.id).toList(), ['uye2']);
      expect(
        await repository.searchGymMembers(gymId: 'salon1', search: 'zz'),
        isEmpty,
      );
    },
  );
}
