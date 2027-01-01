// P-10.1 – Takviye kataloğu: süzgeçler, doğrulayıcılar ve repository
// (AC-10.6 ile ilgili birim denetimleri; BR-SUP-01, BR-SUP-02)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/utils/supplement_utils.dart';
import 'package:yenifit/core/utils/workout_utils.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/supplement.dart';
import 'package:yenifit/repositories/supplement_repository.dart';

import '../appointment/appointment_test_data.dart';

Supplement supplement(
  String name, {
  String gymId = 'global',
  SupplementCategory category = SupplementCategory.protein,
  bool isActive = true,
  String id = '',
  String? description,
  String? warnings,
}) => Supplement(
  id: id,
  gymId: gymId,
  name: name,
  nameLower: name.toLowerCase(),
  category: category,
  defaultDosage: 'Günde 1 ölçek',
  description: description,
  warnings: warnings,
  isActive: isActive,
  createdBy: 'admin',
);

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.content);

  final String content;

  @override
  Future<ByteData> load(String key) async => throw UnimplementedError();

  @override
  Future<String> loadString(String key, {bool cache = true}) async => content;
}

void main() {
  test('AC-10.6 arama ve kategori süzgeci yalnızca eşleşen takviyeleri '
      'gösterir', () {
    final all = [
      supplement('Whey Protein'),
      supplement('Kreatin Monohidrat', category: SupplementCategory.creatine),
      supplement('Kazein Protein'),
      supplement('Eski Ürün', isActive: false),
    ];
    List<String> names({
      String search = '',
      SupplementCategory? category,
      bool activeOnly = false,
    }) => [
      for (final item in SupplementUtils.filterSupplements(
        all,
        search: search,
        category: category,
        activeOnly: activeOnly,
      ))
        item.name,
    ];

    expect(names(), [
      'Eski Ürün',
      'Kazein Protein',
      'Kreatin Monohidrat',
      'Whey Protein',
    ]);
    expect(names(search: 'PROT'), ['Kazein Protein', 'Whey Protein']);
    expect(names(category: SupplementCategory.creatine), [
      'Kreatin Monohidrat',
    ]);
    expect(
      names(search: 'whey', category: SupplementCategory.creatine),
      isEmpty,
    );
    // Plana kalem eklerken pasif takviye çıkarılır.
    expect(names(category: SupplementCategory.protein, activeOnly: true), [
      'Kazein Protein',
      'Whey Protein',
    ]);
  });

  test('AC-10.6 takviye formu doğrulayıcıları', () {
    expect(
      SupplementValidators.name('A'),
      'Takviye adı 2 ile 60 karakter arasında olmalıdır.',
    );
    expect(SupplementValidators.name('Whey Protein'), isNull);
    expect(SupplementValidators.defaultDosage(''), 'Önerilen dozu girin.');
    expect(
      SupplementValidators.defaultDosage('a' * 51),
      'Önerilen dozu girin.',
    );
    expect(SupplementValidators.defaultDosage('Günde 5 g'), isNull);
    expect(
      SupplementValidators.longText('a' * 501),
      'En fazla 500 karakter girebilirsiniz.',
    );
    expect(SupplementValidators.longText(''), isNull);
  });

  test('AC-10.6 düzenleme yetkisi egzersizlerle aynı kurala bağlıdır', () {
    final trainerPermissions = trainerRolePermissions.toSet();
    bool canEdit(
      String recordGymId,
      Set<String> permissions,
      String? userGymId,
    ) => CatalogRules.canEdit(
      recordGymId: recordGymId,
      permissions: permissions,
      userGymId: userGymId,
    );

    expect(canEdit('global', trainerPermissions, 'g1'), isFalse);
    expect(canEdit('g1', trainerPermissions, 'g1'), isTrue);
    expect(canEdit('g2', trainerPermissions, 'g1'), isFalse);
    expect(canEdit('global', Permissions.all.toSet(), null), isTrue);
  });

  group('repository', () {
    late FakeFirebaseFirestore firestore;
    late SupplementRepository repository;
    const admin = AppUser(
      id: 'admin1',
      email: 'admin@ornek.com',
      fullName: 'Platform Yöneticisi',
      fullNameLower: 'platform yöneticisi',
      role: UserRole.superAdmin,
      isActive: true,
    );

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repository = SupplementRepository(
        firestore,
        assets: _FakeBundle(
          '[{"gymId":"global","name":"Whey Protein","nameLower":"whey protein",'
          '"category":"protein","defaultDosage":"Günde 1 ölçek","warnings":"Uyarı",'
          '"isActive":true},'
          '{"gymId":"global","name":"Kreatin","nameLower":"kreatin","category":"creatine",'
          '"defaultDosage":"Günde 5 g","isActive":true}]',
        ),
      );
    });

    test('AC-10.6 antrenörün eklediği salona özel takviye yalnızca o salonda '
        'görünür; ortak kayıtlar her salonda görünür', () async {
      await repository.addSupplement(
        actor: admin,
        supplement: supplement('Whey Protein'),
      );
      await repository.addSupplement(
        actor: trainer,
        supplement: supplement('Salon Karışımı', gymId: 'g1'),
      );

      final own = await repository.watchCatalog(gymId: 'g1').first;
      final other = await repository.watchCatalog(gymId: 'g2').first;
      final noGym = await repository.watchCatalog().first;

      expect(own.map((s) => s.name).toList(), [
        'Salon Karışımı',
        'Whey Protein',
      ]);
      expect(other.map((s) => s.name).toList(), ['Whey Protein']);
      expect(noGym.map((s) => s.name).toList(), ['Whey Protein']);
      expect(own.first.gymId, 'g1');
      expect(own.first.createdBy, 't1');
      expect(own.first.nameLower, 'salon karışımı');
    });

    test(
      'AC-10.6 takviye düzenlenir ve pasifleştirilir; kataloğu değişmez',
      () async {
        await repository.addSupplement(
          actor: trainer,
          supplement: supplement(
            'Salon Karışımı',
            gymId: 'g1',
            description: 'Eski açıklama',
            warnings: 'Eski uyarı',
          ),
        );
        final saved = (await repository.watchCatalog(gymId: 'g1').first).single;

        await repository.updateSupplement(
          Supplement(
            id: saved.id,
            gymId: 'global',
            name: ' Yeni Karışım ',
            nameLower: '',
            category: SupplementCategory.aminoAcid,
            defaultDosage: ' Günde 10 g ',
            description: '',
            warnings: 'Yeni uyarı',
            isActive: false,
            createdBy: 'baskasi',
          ),
        );

        final data =
            (await firestore.collection('supplements').doc(saved.id).get())
                .data()!;
        expect(data['name'], 'Yeni Karışım');
        expect(data['nameLower'], 'yeni karışım');
        expect(data['category'], 'amino_acid');
        expect(data['defaultDosage'], 'Günde 10 g');
        expect(data['warnings'], 'Yeni uyarı');
        expect(data.containsKey('description'), isFalse);
        expect(data['isActive'], isFalse);
        expect(data['gymId'], 'g1');
        expect(data['createdBy'], 't1');
      },
    );

    test(
      'AC-10.6 örnek takviye kataloğu ortak kayıtlar olarak yüklenir',
      () async {
        expect(await repository.hasGlobalRecords(), isFalse);

        final count = await repository.seedSampleCatalog(actor: admin);

        expect(count, 2);
        expect(await repository.hasGlobalRecords(), isTrue);
        final docs = (await firestore.collection('supplements').get()).docs;
        expect(docs.every((doc) => doc.data()['gymId'] == 'global'), isTrue);
        expect(
          docs.every((doc) => doc.data()['createdBy'] == 'admin1'),
          isTrue,
        );
        expect(await repository.watchCatalog(gymId: 'g1').first, hasLength(2));
      },
    );
  });
}
