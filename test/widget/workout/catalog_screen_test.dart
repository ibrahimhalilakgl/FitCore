// P-9.1 – Katalog ekranı, egzersiz sekmesi testi (AC-9.8, AC-9.12)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/screens/common/catalog_exercises_tab.dart';
import 'package:yenifit/screens/common/catalog_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addExercise(
    String id,
    String name, {
    String gymId = 'global',
    String muscleGroup = 'chest',
    bool isActive = true,
    String? description,
  }) {
    return firestore.collection('exercises').doc(id).set({
      'gymId': gymId,
      'name': name,
      'nameLower': name.toLowerCase(),
      'muscleGroup': muscleGroup,
      'equipment': 'barbell',
      'difficulty': 'intermediate',
      'description': ?description,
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

  Future<void> pumpCatalog(WidgetTester tester, String uid) async {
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
  }

  Future<void> tapChip(WidgetTester tester, String label) async {
    final chip = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  testWidgets('AC-9.8 antrenör ortak egzersizde düzenleme düğmesini görmez; '
      'kendi salonunun egzersizinde görür', (tester) async {
    await addExercise('e1', 'Bench Press', description: 'Sehpaya uzanın.');
    await addExercise('e2', 'Atlas Hareketi', gymId: 'g1');
    await addExercise('e3', 'Öteki Salon Hareketi', gymId: 'g2');
    await pumpCatalog(tester, 't1');

    // Başka salonun kaydı listede yoktur.
    expect(find.byType(ExerciseTile), findsNWidgets(2));
    expect(find.text('Öteki Salon Hareketi'), findsNothing);
    expect(find.text('Salona özel'), findsOneWidget);
    expect(find.text('Göğüs • Halter • Orta'), findsNWidgets(2));

    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('Sehpaya uzanın.'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Düzenle'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Atlas Hareketi'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'Düzenle'), findsOneWidget);
  });

  testWidgets('AC-9.12 arama ve kas grubu süzgeci yalnızca eşleşen '
      'egzersizleri gösterir; pasif kayıt etiketle listelenir', (tester) async {
    await addExercise('e1', 'Bench Press');
    await addExercise('e2', 'Squat', muscleGroup: 'legs');
    await addExercise('e3', 'Leg Press', muscleGroup: 'legs', isActive: false);
    await pumpCatalog(tester, 't1');

    expect(find.byType(ExerciseTile), findsNWidgets(3));
    expect(find.text('Pasif'), findsOneWidget);

    await tapChip(tester, 'Bacak');
    expect(find.byType(ExerciseTile), findsNWidgets(2));
    expect(find.text('Bench Press'), findsNothing);

    await tester.enterText(find.byType(TextField), 'press');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(ExerciseTile), findsOneWidget);
    expect(find.text('Leg Press'), findsOneWidget);

    await tapChip(tester, 'Sırt');
    expect(find.text('Aramanızla eşleşen kayıt bulunamadı.'), findsOneWidget);
  });

  testWidgets('AC-9.8 antrenörün eklediği egzersiz kendi salonuna özel '
      'kaydedilir', (tester) async {
    await pumpCatalog(tester, 't1');
    expect(find.text('Katalogda egzersiz yok'), findsOneWidget);
    // Ortak kataloğu yönetmeyen kullanıcıya örnek katalog düğmesi görünmez.
    expect(find.text('Örnek kataloğu yükle'), findsNothing);

    await tester.tap(
      find.widgetWithText(FloatingActionButton, 'Egzersiz ekle'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();
    expect(
      find.text('Egzersiz adı 2 ile 60 karakter arasında olmalıdır.'),
      findsOneWidget,
    );
    expect(find.text('Bu alan zorunludur.'), findsNWidgets(3));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Egzersiz adı'),
      'Atlas Taşı Kaldırma',
    );
    await tester.tap(find.text('Kas grubu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tüm vücut').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ekipman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diğer').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zorluk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İleri').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final saved = (await firestore.collection('exercises').get()).docs.single
        .data();
    expect(saved['gymId'], 'g1');
    expect(saved['name'], 'Atlas Taşı Kaldırma');
    expect(saved['muscleGroup'], 'full_body');
    expect(saved['equipment'], 'other');
    expect(saved['difficulty'], 'advanced');
    expect(saved['isActive'], isTrue);
    expect(saved['createdBy'], 't1');
    expect(find.text('Atlas Taşı Kaldırma'), findsOneWidget);
    expect(find.text('Salona özel'), findsOneWidget);
  });

  testWidgets('AC-9.8 platform yöneticisi boş katalogda "Örnek kataloğu '
      'yükle" düğmesini görür; yüklenen egzersizler ortak katalogdadır', (
    tester,
  ) async {
    await pumpCatalog(tester, 'admin1');
    expect(
      find.widgetWithText(OutlinedButton, 'Örnek kataloğu yükle'),
      findsOneWidget,
    );

    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Örnek kataloğu yükle'),
    );
    // Örnek veri dosyası gerçek zamanla okunur.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    final docs = (await firestore.collection('exercises').get()).docs;
    expect(docs.length, greaterThanOrEqualTo(40));
    expect(docs.every((doc) => doc.data()['gymId'] == 'global'), isTrue);
    expect(find.text('Örnek kataloğu yükle'), findsNothing);
    expect(find.text('Salona özel'), findsNothing);
    // Platform yöneticisi ortak egzersizi düzenleyebilir.
    await tester.tap(find.byType(ExerciseTile).first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, 'Düzenle'), findsOneWidget);
  });
}
