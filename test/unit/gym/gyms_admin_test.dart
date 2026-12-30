// P-5.5 – Salonların askıya alınması ve yeniden açılması (AC-5.13)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/gym_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late GymRepository repository;
  const admin = AppUser(
    id: 'admin1',
    email: 'admin@ornek.com',
    fullName: 'Platform Yöneticisi',
    fullNameLower: 'platform yöneticisi',
    role: UserRole.superAdmin,
    isActive: true,
  );

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    repository = GymRepository(firestore);
    for (final entry in {'g1': 'atlas spor', 'g2': 'güç spor'}.entries) {
      await firestore.collection('gyms').doc(entry.key).set({
        'name': entry.value,
        'nameLower': entry.value,
        'city': 'Gaziantep',
        'ownerId': 'sahip_${entry.key}',
        'status': 'active',
      });
    }
  });

  test('AC-5.13 askıya alınan salon etkin listeden çıkar ama tüm salonlar '
      'listesinde kalır', () async {
    final gym = (await repository.watchGym('g2').first)!;

    await repository.suspend(actor: admin, gym: gym);

    expect((await repository.fetchActiveGyms()).map((g) => g.id).toList(), [
      'g1',
    ]);
    final all = await repository.fetchAllGyms();
    expect(all.map((g) => g.id).toList(), ['g1', 'g2']);
    expect(all.last.status, GymStatus.suspended);
    final log = (await firestore.collection('audit_logs').get()).docs.single
        .data();
    expect(log['action'], 'gym.suspended');
    expect(log['gymId'], 'g2');
    expect(log['summary'], 'güç spor askıya alındı');
    // Sahip ve diğer alanlar değişmez.
    expect(
      (await firestore.collection('gyms').doc('g2').get()).data()!['ownerId'],
      'sahip_g2',
    );
  });

  test(
    'AC-5.13 yeniden açılan salon etkin listeye döner ve işlem kaydı yazılır',
    () async {
      await repository.suspend(
        actor: admin,
        gym: (await repository.watchGym('g2').first)!,
      );

      await repository.reactivate(
        actor: admin,
        gym: (await repository.watchGym('g2').first)!,
      );

      expect((await repository.fetchActiveGyms()).map((g) => g.id).toList(), [
        'g1',
        'g2',
      ]);
      final actions = (await firestore.collection('audit_logs').get()).docs
          .map((doc) => doc.data()['action'])
          .toSet();
      expect(actions, {'gym.suspended', 'gym.reactivated'});
    },
  );

  test('AC-5.13 tüm salonlar ada göre aranır', () async {
    expect((await repository.fetchAllGyms(search: 'GÜ')).single.id, 'g2');
    expect(await repository.fetchAllGyms(search: 'yok'), isEmpty);
  });
}
