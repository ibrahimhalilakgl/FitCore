// P-10.1 – Katalog ekranı, takviye sekmesi testi (AC-10.6)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/screens/common/catalog_screen.dart';
import 'package:yenifit/screens/common/catalog_supplements_tab.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addSupplement(
    String id,
    String name, {
    String gymId = 'global',
    String category = 'protein',
    bool isActive = true,
    String? warnings,
  }) {
    return firestore.collection('supplements').doc(id).set({
      'gymId': gymId,
      'name': name,
      'nameLower': name.toLowerCase(),
      'category': category,
      'description': 'Açıklama metni',
      'defaultDosage': 'Günde 1 ölçek',
      'warnings': ?warnings,
      'isActive': isActive,
      'createdBy': 'admin1',
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await firestore.collection('roles').doc('super_admin').set({
      'name': 'Platform Yöneticisi',
      'description': 'Platform',
      'permissions': Permissions.all,
      'isSystem': true,
      'sortOrder': 1,
    });
    await firestore.collection('users').doc('admin1').set({
      'email': 'admin@ornek.com',
      'fullName': 'Platform Yöneticisi',
      'fullNameLower': 'platform yöneticisi',
      'role': 'super_admin',
      'isActive': true,
    });
  });

  /// Kataloğu açar ve "Takviyeler" sekmesine geçer.
  Future<void> pumpSupplements(WidgetTester tester, String uid) async {
    tester.view.physicalSize = const Size(1080, 5400);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: uid, email: '$uid@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: CatalogScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Takviyeler'));
    await tester.pumpAndSettle();
  }

  testWidgets('AC-10.6 takviyeler ad, kategori ve önerilen dozla listelenir; '
      'antrenör ortak takviyeyi düzenleyemez, salonunkini düzenleyebilir', (
    tester,
  ) async {
    await addSupplement(
      's1',
      'Whey Protein',
      warnings: 'Süt alerjisi olanlar kullanmamalıdır.',
    );
    await addSupplement(
      's2',
      'Salon Karışımı',
      gymId: 'g1',
      category: 'amino_acid',
    );
    await addSupplement('s3', 'Öteki Salon Ürünü', gymId: 'g2');
    await addSupplement('s4', 'Eski Ürün', isActive: false);
    await pumpSupplements(tester, 't1');

    expect(find.byType(SupplementTile), findsNWidgets(3));
    expect(find.text('Öteki Salon Ürünü'), findsNothing);
    expect(find.text('Protein • Günde 1 ölçek'), findsNWidgets(2));
    expect(find.text('Amino asit • Günde 1 ölçek'), findsOneWidget);
    expect(find.text('Salona özel'), findsOneWidget);
    expect(find.text('Pasif'), findsOneWidget);

    // Ayrıntıda açıklama ve uyarı metni
    await tester.tap(find.text('Whey Protein'));
    await tester.pumpAndSettle();
    expect(find.text('Açıklama metni'), findsOneWidget);
    expect(find.text('Süt alerjisi olanlar kullanmamalıdır.'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Düzenle'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salon Karışımı'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'Düzenle'), findsOneWidget);
  });

  testWidgets('AC-10.6 antrenörün eklediği takviye kendi salonuna özel '
      'kaydedilir', (tester) async {
    await pumpSupplements(tester, 't1');
    expect(find.text('Katalogda takviye yok'), findsOneWidget);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Takviye ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();
    expect(
      find.text('Takviye adı 2 ile 60 karakter arasında olmalıdır.'),
      findsOneWidget,
    );
    expect(find.text('Önerilen dozu girin.'), findsOneWidget);
    expect(find.text('Bu alan zorunludur.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Takviye adı'),
      'Salon Karışımı',
    );
    await tester.tap(find.text('Kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kreatin').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Önerilen doz'),
      'Günde 5 g',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final saved = (await firestore.collection('supplements').get()).docs.single
        .data();
    expect(saved['gymId'], 'g1');
    expect(saved['name'], 'Salon Karışımı');
    expect(saved['category'], 'creatine');
    expect(saved['defaultDosage'], 'Günde 5 g');
    expect(saved['createdBy'], 't1');
    expect(saved.containsKey('warnings'), isFalse);
    expect(find.text('Kreatin • Günde 5 g'), findsOneWidget);
  });

  testWidgets('AC-10.6 "Örnek kataloğu yükle" takviyeleri de egzersizleri de '
      'ortak kataloğa yükler', (tester) async {
    await pumpSupplements(tester, 'admin1');

    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Örnek kataloğu yükle'),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();

    final supplements = (await firestore.collection('supplements').get()).docs;
    final exercises = (await firestore.collection('exercises').get()).docs;
    expect(supplements.length, greaterThanOrEqualTo(12));
    expect(supplements.every((doc) => doc.data()['gymId'] == 'global'), isTrue);
    expect(exercises.length, greaterThanOrEqualTo(40));
    expect(find.text('Örnek kataloğu yükle'), findsNothing);
    expect(find.byType(SupplementTile), findsWidgets);
  });
}
