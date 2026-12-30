// P-6.2 – Paketler ekranı testi (AC-6.7)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/screens/gym/packages_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await firestore.collection('roles').doc('gym_owner').set({
      'name': 'Salon Yöneticisi',
      'description': 'Salon',
      'permissions': Permissions.gym,
      'isSystem': false,
      'sortOrder': 2,
    });
    await firestore.collection('users').doc('sahip1').set({
      'email': 'sahip@ornek.com',
      'fullName': 'Salon Sahibi',
      'fullNameLower': 'salon sahibi',
      'role': 'gym_owner',
      'gymId': 'g1',
      'isActive': true,
    });
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: 'sahip1', email: 'sahip@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: PackagesScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('AC-6.7 paket yokken boş durum görünür; eklenen paket listeye '
      'gelir', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Henüz paket tanımlamadınız'), findsOneWidget);
    expect(
      find.text('Üyelik verebilmek için önce paket ekleyin.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Paket ekle'));
    await tester.pumpAndSettle();
    // Boş formda doğrulama mesajları
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();
    expect(
      find.text('Paket adı 2 ile 40 karakter arasında olmalıdır.'),
      findsOneWidget,
    );
    expect(find.text('Bu alan zorunludur.'), findsNWidgets(2));

    await tester.enterText(field('Paket adı'), 'Aylık');
    await tester.enterText(field('Süre (gün)'), '30');
    await tester.enterText(field('Fiyat (₺)'), '1500');
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Aylık'), findsOneWidget);
    expect(find.text('30 gün • 1.500,00 ₺'), findsOneWidget);
    final saved = (await firestore.collection('membership_packages').get())
        .docs
        .single
        .data();
    expect(saved['gymId'], 'g1');
    expect(saved['isActive'], isTrue);
    expect(saved.containsKey('description'), isFalse);
  });

  testWidgets('AC-6.7 aynı adla ikinci etkin paket eklenmek istenince hata '
      'alt sayfada görünür; pasif paket "Pasif" etiketiyle listelenir', (
    tester,
  ) async {
    await firestore.collection('membership_packages').add({
      'gymId': 'g1',
      'name': 'Aylık',
      'durationDays': 30,
      'price': 1500,
      'isActive': true,
    });
    await firestore.collection('membership_packages').add({
      'gymId': 'g1',
      'name': 'Eski Kampanya',
      'durationDays': 90,
      'price': 3000,
      'isActive': false,
    });
    await pumpScreen(tester);
    expect(find.text('Pasif'), findsOneWidget);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Paket ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Paket adı'), 'aylık');
    await tester.enterText(field('Süre (gün)'), '30');
    await tester.enterText(field('Fiyat (₺)'), '1600');
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Bu adla etkin bir paket zaten var.'), findsOneWidget);
    expect(
      (await firestore.collection('membership_packages').get()).docs,
      hasLength(2),
    );
  });

  testWidgets('AC-6.7 paket düzenleme alt sayfasından pasifleştirilir', (
    tester,
  ) async {
    final doc = await firestore.collection('membership_packages').add({
      'gymId': 'g1',
      'name': 'Aylık',
      'durationDays': 30,
      'price': 1500,
      'isActive': true,
    });
    await pumpScreen(tester);

    await tester.tap(find.text('Aylık'));
    await tester.pumpAndSettle();
    expect(find.text('Paketi düzenle'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    expect((await doc.get()).data()!['isActive'], isFalse);
    expect(find.text('Pasif'), findsOneWidget);
  });
}
