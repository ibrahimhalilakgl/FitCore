// P-5.2 – Salon başvuruları ekranı testi (AC-5.6)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/admin/gym_applications_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await firestore.collection('users').doc('admin1').set({
      'email': 'admin1@ornek.com',
      'fullName': 'Ana Yönetici',
      'fullNameLower': 'ana yönetici',
      'role': 'super_admin',
      'isActive': true,
    });
    await firestore.collection('users').doc('uye1').set({
      'email': 'ayse@ornek.com',
      'fullName': 'Ayşe Kaya',
      'fullNameLower': 'ayşe kaya',
      'role': 'member',
      'isActive': true,
    });
    await firestore.collection('gym_applications').doc('uye1').set({
      'applicantId': 'uye1',
      'applicantName': 'Ayşe Kaya',
      'applicantEmail': 'ayse@ornek.com',
      'gymName': 'Güç Spor',
      'city': 'Gaziantep',
      'address': 'Örnek Mah. 1. Sok. No: 1',
      'phone': '3421234567',
      'status': 'pending',
      'createdAt': DateTime(2026, 12, 29),
    });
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
        child: const MaterialApp(home: GymApplicationsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder dialogButton(String label) => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.widgetWithText(FilledButton, label),
  );
  Future<String> status() async =>
      (await firestore.collection('gym_applications').doc('uye1').get())
              .data()!['status']
          as String;

  testWidgets(
    'AC-5.6 nedensiz ret engellenir; nedenle ret başvuruyu reddeder',
    (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.text('Güç Spor'));
      await tester.pumpAndSettle();
      expect(find.text('ayse@ornek.com'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Reddet'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Reddet'));
      await tester.pumpAndSettle();
      expect(
        find.text('Ret nedeni en az 10 karakter olmalıdır.'),
        findsOneWidget,
      );
      expect(await status(), 'pending');

      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        'Adres bilgisi eksik yazılmış.',
      );
      await tester.tap(dialogButton('Reddet'));
      await tester.pumpAndSettle();

      expect(await status(), 'rejected');
      expect(find.text('Başvuru reddedildi.'), findsOneWidget);
      expect(find.text('Bekleyen başvuru yok'), findsOneWidget);
    },
  );

  testWidgets('AC-5.6 onay, onay penceresinden sonra salonu oluşturur ve '
      'başvuru Onaylanan süzgecinde görünür', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.text('Güç Spor'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Onayla'));
    await tester.pumpAndSettle();
    expect(find.textContaining('bu salonun yöneticisi olacak'), findsOneWidget);
    await tester.tap(dialogButton('Onayla'));
    await tester.pumpAndSettle();

    expect(await status(), 'approved');
    expect((await firestore.collection('gyms').get()).docs, hasLength(1));
    expect(
      (await firestore.collection('users').doc('uye1').get()).data()!['role'],
      'gym_owner',
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Onaylanan'));
    await tester.pumpAndSettle();
    expect(find.text('Güç Spor'), findsOneWidget);
    expect(find.text('Onaylandı'), findsOneWidget);
  });
}
