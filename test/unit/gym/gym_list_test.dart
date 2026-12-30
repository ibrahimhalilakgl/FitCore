// P-5.3 – Salon listesi, çalışma saati metinleri ve salona katılma testleri
// (AC-5.11, AC-5.13)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/gym_rules.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/gym.dart';
import 'package:yenifit/repositories/gym_repository.dart';
import 'package:yenifit/repositories/user_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late GymRepository gyms;
  late UserRepository users;
  const member = AppUser(
    id: 'uye1',
    email: 'uye@ornek.com',
    fullName: 'Üye Bir',
    fullNameLower: 'üye bir',
    role: UserRole.member,
    isActive: true,
  );

  Future<void> addGym(
    String id,
    String name,
    String city, {
    String status = 'active',
  }) {
    return firestore.collection('gyms').doc(id).set({
      'name': name,
      'nameLower': name.toLowerCase(),
      'city': city,
      'status': status,
      'themeColor': '#1976D2',
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    gyms = GymRepository(firestore);
    users = UserRepository(firestore);
    await addGym('g1', 'atlas spor', 'Ankara');
    await addGym('g2', 'güç spor', 'Gaziantep');
    await addGym('g3', 'atak fitness', 'Gaziantep');
    await addGym('g4', 'askıdaki salon', 'Ankara', status: 'suspended');
    await firestore.collection('users').doc('uye1').set(member.toMap());
  });

  test(
    'AC-5.13 askıya alınan salon etkin salonlar listesinde görünmez',
    () async {
      final list = await gyms.fetchActiveGyms();

      expect(list.map((g) => g.id).toList(), ['g3', 'g1', 'g2']);
      expect(list.map((g) => g.id), isNot(contains('g4')));
      expect(await gyms.fetchActiveGyms(search: 'askı'), isEmpty);
    },
  );

  test('AC-5.13 salon ada göre aranır ve şehre göre süzülür', () async {
    expect(
      (await gyms.fetchActiveGyms(search: 'At')).map((g) => g.id).toList(),
      ['g3', 'g1'],
    );
    expect(
      (await gyms.fetchActiveGyms(city: 'Gaziantep')).map((g) => g.id).toList(),
      ['g3', 'g2'],
    );
    expect(
      (await gyms.fetchActiveGyms(search: 'gü', city: 'Gaziantep')).single.id,
      'g2',
    );
    expect(await gyms.fetchActiveGyms(city: 'İzmir'), isEmpty);
  });

  test('AC-5.11 üye etkin bir salona katılınca gymId atanır', () async {
    await users.joinGym(user: member, gymId: 'g2');

    expect((await users.watchUser('uye1').first)!.gymId, 'g2');
  });

  test('AC-5.11 askıdaki salona, salonu varken ve bekleyen başvuru varken '
      'katılınamaz', () async {
    await expectLater(
      users.joinGym(user: member, gymId: 'g4'),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'mesaj',
          'Bu salon şu anda yeni üye kabul etmiyor.',
        ),
      ),
    );
    await expectLater(
      users.joinGym(
        user: member.copyWith(gymId: 'g1'),
        gymId: 'g2',
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await firestore.collection('gym_applications').doc('uye1').set({
      'status': 'pending',
    });
    await expectLater(
      users.joinGym(user: member, gymId: 'g2'),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'mesaj',
          'Bekleyen salon başvurunuz varken bir salona katılamazsınız.',
        ),
      ),
    );
    expect((await users.watchUser('uye1').first)!.gymId, isNull);

    // Reddedilmiş başvuru katılmaya engel değildir.
    await firestore.collection('gym_applications').doc('uye1').update({
      'status': 'rejected',
    });
    await users.joinGym(user: member, gymId: 'g2');
    expect((await users.watchUser('uye1').first)!.gymId, 'g2');
  });

  test('AC-5.13 çalışma saati metinleri: bugünkü saat ve kapalı gün', () {
    const hours = {
      'mon': DayHours(open: '07:00', close: '23:00', closed: false),
      'sun': DayHours(open: '09:00', close: '18:00', closed: true),
    };
    final monday = DateTime(2026, 12, 28);
    final sunday = DateTime(2026, 12, 27);
    final tuesday = DateTime(2026, 12, 29);

    expect(GymHours.dayKey(monday), 'mon');
    expect(GymHours.dayKey(sunday), 'sun');
    expect(GymHours.todayText(hours, monday), 'Bugün 07:00–23:00');
    expect(GymHours.todayText(hours, sunday), 'Bugün kapalı');
    expect(GymHours.todayText(hours, tuesday), 'Bugün kapalı');
    expect(GymHours.rangeText(hours['mon']), '07:00–23:00');
    expect(GymHours.rangeText(hours['sun']), 'Kapalı');
    expect(GymHours.dayLabels.keys.toList(), DayHours.weekdays);
  });
}
