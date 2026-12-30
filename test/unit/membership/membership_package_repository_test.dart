// P-6.2 – Paket repository'si testleri (AC-6.7)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/repositories/membership_package_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late MembershipPackageRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = MembershipPackageRepository(firestore);
  });

  Future<void> add(String name, {bool isActive = true, String gymId = 'g1'}) {
    return repository.addPackage(
      gymId: gymId,
      name: name,
      durationDays: 30,
      price: 1500,
      isActive: isActive,
    );
  }

  final duplicate = throwsA(
    isA<ValidationFailure>().having(
      (f) => f.message,
      'mesaj',
      'Bu adla etkin bir paket zaten var.',
    ),
  );

  test('AC-6.7 aynı adla ikinci etkin paket eklenemez', () async {
    await add('Aylık');

    await expectLater(add('Aylık'), duplicate);
    // Büyük-küçük harf ve boşluk farkı aynı ad sayılır.
    await expectLater(add('  AYLIK '), duplicate);
    expect(
      (await firestore.collection('membership_packages').get()).docs,
      hasLength(1),
    );
    // Başka salonda aynı ad kullanılabilir.
    await add('Aylık', gymId: 'g2');
  });

  test('AC-6.7 pasif paket etkin paketler arasında yer almaz; paketler etkin '
      'olanlar üstte sıralanır', () async {
    await add('Yıllık');
    await add('Eski Kampanya', isActive: false);
    await add('Aylık');

    final all = await repository.watchPackages('g1').first;
    final active = await repository.watchActivePackages('g1').first;

    expect(all.map((p) => p.name).toList(), [
      'Aylık',
      'Yıllık',
      'Eski Kampanya',
    ]);
    expect(active.map((p) => p.name).toList(), ['Aylık', 'Yıllık']);
  });

  test('AC-6.7 pasif paketle aynı adda etkin paket eklenebilir; pasif paket '
      'etkinleştirilirken ad çakışması denetlenir', () async {
    await add('Aylık', isActive: false);
    await add('Aylık');
    final passive = (await repository.watchPackages('g1').first).last;
    expect(passive.isActive, isFalse);

    await expectLater(
      repository.updatePackage(passive.copyWith(isActive: true)),
      duplicate,
    );
  });

  test('AC-6.7 paket düzenlenir ve pasifleştirilir; kayıt silinmez', () async {
    await repository.addPackage(
      gymId: 'g1',
      name: 'Aylık',
      description: 'Sınırsız giriş',
      durationDays: 30,
      price: 1500,
    );
    await add('Yıllık');
    final monthly = (await repository.watchPackages('g1').first).first;

    // Kendi adını koruyarak güncelleme çakışma sayılmaz.
    await repository.updatePackage(
      monthly.copyWith(durationDays: 31, price: 1750.5, isActive: false),
    );
    // Başka bir etkin paketin adına çevrilemez.
    await expectLater(
      repository.updatePackage(monthly.copyWith(name: 'yıllık')),
      duplicate,
    );

    final data =
        (await firestore
                .collection('membership_packages')
                .doc(monthly.id)
                .get())
            .data()!;
    expect(data['durationDays'], 31);
    expect(data['price'], 1750.5);
    expect(data['isActive'], isFalse);
    expect(data['description'], 'Sınırsız giriş');
    expect(data['gymId'], 'g1');
    expect(
      (await firestore.collection('membership_packages').get()).docs,
      hasLength(2),
    );
  });

  test('AC-6.7 paket formu doğrulayıcıları', () {
    expect(
      MembershipValidators.packageName('A'),
      'Paket adı 2 ile 40 karakter arasında olmalıdır.',
    );
    expect(MembershipValidators.packageName('A' * 41), isNotNull);
    expect(MembershipValidators.packageName('3 Aylık'), isNull);
    expect(
      MembershipValidators.durationDays('0'),
      'Değer 1 ile 730 arasında olmalıdır.',
    );
    expect(
      MembershipValidators.durationDays('731'),
      'Değer 1 ile 730 arasında olmalıdır.',
    );
    expect(
      MembershipValidators.durationDays('30,5'),
      'Değer 1 ile 730 arasında olmalıdır.',
    );
    expect(MembershipValidators.durationDays(''), 'Bu alan zorunludur.');
    expect(MembershipValidators.durationDays('730'), isNull);
    expect(MembershipValidators.price('abc'), 'Geçerli bir fiyat girin.');
    expect(MembershipValidators.price('-1'), 'Geçerli bir fiyat girin.');
    expect(MembershipValidators.price('1000001'), 'Geçerli bir fiyat girin.');
    expect(MembershipValidators.price(''), 'Bu alan zorunludur.');
    expect(MembershipValidators.price('0'), isNull);
    expect(MembershipValidators.price('1499,90'), isNull);
    expect(
      MembershipValidators.packageDescription('a' * 201),
      'En fazla 200 karakter girebilirsiniz.',
    );
  });
}
