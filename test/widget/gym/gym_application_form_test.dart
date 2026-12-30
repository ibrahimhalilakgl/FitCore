// P-5.1 – Salon başvurusu formu testi (AC-5.2)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/member/gym_application_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await firestore.collection('users').doc('uye1').set({
      'email': 'ayse@ornek.com',
      'fullName': 'Ayşe Kaya',
      'fullNameLower': 'ayşe kaya',
      'role': 'member',
      'isActive': true,
    });
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: 'uye1', email: 'ayse@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: GymApplicationScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('AC-5.2 eksik ve geçersiz alanlarla gönderilince alan altında '
      'hata görünür ve kayıt oluşmaz', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(field('Salon adı'), 'Gü');
    await tester.enterText(field('Adres'), 'Kısa');
    await tester.enterText(field('Telefon'), '0342123');
    await tester.tap(find.widgetWithText(FilledButton, 'Başvur'));
    await tester.pumpAndSettle();

    expect(
      find.text('Salon adı 3 ile 60 karakter arasında olmalıdır.'),
      findsOneWidget,
    );
    expect(find.text('Bu alan zorunludur.'), findsOneWidget); // şehir
    expect(find.text('Adres en az 10 karakter olmalıdır.'), findsOneWidget);
    expect(
      find.text('Telefon numarasını başında 0 olmadan 10 hane olarak girin.'),
      findsOneWidget,
    );
    expect(
      (await firestore.collection('gym_applications').get()).docs,
      isEmpty,
    );
  });

  testWidgets('AC-5.2 bekleyen başvuruda form yerine özet ve geri çekme '
      'düğmesi gösterilir', (tester) async {
    await firestore.collection('gym_applications').doc('uye1').set({
      'applicantId': 'uye1',
      'applicantName': 'Ayşe Kaya',
      'applicantEmail': 'ayse@ornek.com',
      'gymName': 'Güç Spor',
      'city': 'Gaziantep',
      'address': 'Örnek Mah. 1. Sok. No: 1',
      'phone': '3421234567',
      'status': 'pending',
    });
    await pumpScreen(tester);

    expect(find.text('Güç Spor'), findsOneWidget);
    expect(find.text('Bekliyor'), findsOneWidget);
    expect(find.text('Başvuruyu geri çek'), findsOneWidget);
    expect(field('Salon adı'), findsNothing);
  });

  testWidgets(
    'AC-5.2 reddedilen başvuruda ret nedeni ve dolu form gösterilir',
    (tester) async {
      await firestore.collection('gym_applications').doc('uye1').set({
        'applicantId': 'uye1',
        'applicantName': 'Ayşe Kaya',
        'applicantEmail': 'ayse@ornek.com',
        'gymName': 'Güç Spor',
        'city': 'Gaziantep',
        'address': 'Örnek Mah. 1. Sok. No: 1',
        'phone': '3421234567',
        'status': 'rejected',
        'rejectionReason': 'Adres eksik yazılmış.',
      });
      await pumpScreen(tester);

      expect(find.textContaining('Adres eksik yazılmış.'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Yeniden başvur'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextFormField>(field('Salon adı')).controller!.text,
        'Güç Spor',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Yeniden başvur'));
      await tester.pumpAndSettle();
      final data =
          (await firestore.collection('gym_applications').doc('uye1').get())
              .data()!;
      expect(data['status'], 'pending');
      expect(data.containsKey('rejectionReason'), isFalse);
    },
  );
}
