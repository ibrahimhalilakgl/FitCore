// P-4.2 – Kullanıcı yönetimi ekranı testi (AC-4.5)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/admin/users_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addUser(
    String id,
    String name,
    String role, {
    bool isActive = true,
  }) {
    return firestore.collection('users').doc(id).set({
      'email': '$id@ornek.com',
      'fullName': name,
      'fullNameLower': name.toLowerCase(),
      'role': role,
      'isActive': isActive,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await addUser('admin1', 'Ana Yönetici', 'super_admin');
    await addUser('uye1', 'Burak Üye', 'member');
    await addUser('sahip1', 'Cem Sahip', 'gym_owner');
    await addUser('pasif1', 'Deniz Pasif', 'member', isActive: false);
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: 'admin1', email: 'admin1@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: UsersScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('AC-4.5 platform yöneticisinin kendi satırında rol ve '
      'pasifleştirme işlemleri görünmez', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Ana Yönetici'), findsOneWidget);
    expect(find.text('Pasif'), findsOneWidget);

    await tester.tap(find.text('Ana Yönetici'));
    await tester.pumpAndSettle();

    expect(find.text('admin1@ornek.com'), findsWidgets);
    expect(find.textContaining('Rolü değiştir'), findsNothing);
    expect(find.text('Hesabı pasifleştir'), findsNothing);
  });

  testWidgets('AC-4.5 başka kullanıcının satırında yalnızca izinli işlemler '
      'görünür', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Burak Üye'));
    await tester.pumpAndSettle();
    expect(find.text('Rolü değiştir: Platform Yöneticisi'), findsOneWidget);
    expect(find.text('Hesabı pasifleştir'), findsOneWidget);
    Navigator.of(tester.element(find.text('Hesabı pasifleştir'))).pop();
    await tester.pumpAndSettle();

    // Salon yöneticisinin rolü bu ekrandan değiştirilemez.
    await tester.tap(find.text('Cem Sahip'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rolü değiştir'), findsNothing);
    expect(find.text('Hesabı pasifleştir'), findsOneWidget);
  });

  testWidgets('AC-4.5 salon yöneticisi pasifleştirilirken uyarı gösterilir ve '
      'onaydan sonra hesap pasifleşir', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Cem Sahip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesabı pasifleştir'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Bu kullanıcı bir salonun yöneticisidir.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Hesabı pasifleştir'));
    await tester.pumpAndSettle();

    final record = (await firestore.collection('users').doc('sahip1').get())
        .data()!;
    expect(record['isActive'], isFalse);
    expect((await firestore.collection('audit_logs').get()).docs, hasLength(1));
    expect(find.text('Hesap pasifleştirildi.'), findsOneWidget);
  });

  testWidgets('AC-4.5 rol süzgeci ve arama listeyi daraltır', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Salon Yöneticisi'));
    await tester.pumpAndSettle();
    expect(find.text('Cem Sahip'), findsOneWidget);
    expect(find.text('Burak Üye'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tümü'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Aramanızla eşleşen kayıt bulunamadı.'), findsOneWidget);
  });
}
