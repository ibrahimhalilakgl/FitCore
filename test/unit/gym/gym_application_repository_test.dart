// P-5.1 – Salon başvurusu repository testleri (AC-5.1, AC-5.3)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/gym_application_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late GymApplicationRepository repository;
  const applicant = AppUser(
    id: 'uye1',
    email: 'ayse@ornek.com',
    fullName: 'Ayşe Kaya',
    fullNameLower: 'ayşe kaya',
    role: UserRole.member,
    isActive: true,
  );
  const input = GymApplicationInput(
    gymName: ' Güç Spor ',
    city: 'Gaziantep',
    address: 'Örnek Mah. 1. Sok. No: 1',
    phone: '3421234567',
    description: 'Mahalle salonu',
  );

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = GymApplicationRepository(firestore);
  });

  test(
    'AC-5.1 salonsuz kullanıcının başvurusu "pending" olarak oluşur',
    () async {
      expect(await repository.watchApplication('uye1').first, isNull);

      await repository.submit(user: applicant, input: input);

      final application = (await repository.watchApplication('uye1').first)!;
      expect(application.id, 'uye1');
      expect(application.status, ApplicationStatus.pending);
      expect(application.applicantId, 'uye1');
      expect(application.applicantName, 'Ayşe Kaya');
      expect(application.applicantEmail, 'ayse@ornek.com');
      expect(application.gymName, 'Güç Spor');
      expect(application.city, 'Gaziantep');
      expect(application.description, 'Mahalle salonu');
      expect(application.createdAt, isNotNull);
    },
  );

  test('AC-5.1 bir salona bağlı kullanıcı başvuru yapamaz', () async {
    await expectLater(
      repository.submit(
        user: applicant.copyWith(gymId: 'salon1'),
        input: input,
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'mesaj',
          'Salon başvurusu yapabilmek için bir salona bağlı olmamalısınız.',
        ),
      ),
    );
    expect(
      (await firestore.collection('gym_applications').get()).docs,
      isEmpty,
    );
  });

  test('AC-5.3 bekleyen başvuru geri çekilince kayıt silinir', () async {
    await repository.submit(user: applicant, input: input);

    await repository.withdraw('uye1');

    expect(await repository.watchApplication('uye1').first, isNull);
    expect(
      (await firestore.collection('gym_applications').get()).docs,
      isEmpty,
    );
  });

  test('AC-5.3 reddedilen başvuru yeniden gönderilince aynı kayıt "pending" '
      'olur ve ret nedeni temizlenir', () async {
    await repository.submit(user: applicant, input: input);
    await firestore.collection('gym_applications').doc('uye1').update({
      'status': 'rejected',
      'rejectionReason': 'Adres eksik yazılmış.',
      'reviewedBy': 'admin1',
    });

    await repository.resubmit(
      user: applicant,
      input: const GymApplicationInput(
        gymName: 'Güç Spor',
        city: 'Gaziantep',
        address: 'Örnek Mah. 1. Sok. No: 1 Şahinbey',
        phone: '3421234567',
      ),
    );

    final docs = await firestore.collection('gym_applications').get();
    expect(docs.docs, hasLength(1));
    final data = docs.docs.single.data();
    expect(data['status'], 'pending');
    expect(data.containsKey('rejectionReason'), isFalse);
    expect(data.containsKey('reviewedBy'), isFalse);
    expect(data['address'], 'Örnek Mah. 1. Sok. No: 1 Şahinbey');
    // Açıklama boş gönderildiyse kayıttan silinir.
    expect(data.containsKey('description'), isFalse);
    expect(data['applicantId'], 'uye1');
  });
}
