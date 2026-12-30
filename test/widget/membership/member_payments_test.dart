// P-6.6 – Üye detayındaki Ödemeler bölümü testi (AC-6.13)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/screens/gym/member_detail_screen.dart';
import 'package:yenifit/screens/gym/member_payments_section.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/membership/membership_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedGym(firestore);
    await seedMember(firestore, 'u1', 'Ali Kaya');
  });

  Future<String> addPayment(num amount, DateTime paidAt) async {
    final doc = await firestore.collection('payments').add({
      'gymId': 'g1',
      'memberId': 'u1',
      'memberName': 'Ali Kaya',
      'type': 'membership',
      'amount': amount,
      'method': 'cash',
      'paidAt': Timestamp.fromDate(paidAt),
      'status': 'completed',
      'createdBy': 'sahip1',
    });
    return doc.id;
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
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
        child: const MaterialApp(home: MemberDetailScreen(memberId: 'u1')),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('AC-6.13 ödemeler yeniden eskiye listelenir; ödeme yokken bilgi '
      'metni görünür', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Ödeme kaydı yok.'), findsOneWidget);

    await addPayment(1500, DateTime(2027, 1, 5));
    await addPayment(750, DateTime(2027, 1, 18));
    await tester.pumpAndSettle();

    final amounts = [
      for (final tile in tester.widgetList<PaymentTile>(
        find.byType(PaymentTile),
      ))
        tile.payment.amount,
    ];
    expect(amounts, [750, 1500]);
    expect(find.text('750,00 ₺'), findsOneWidget);
    expect(find.text('Üyelik • Nakit • 18 Ocak 2027'), findsOneWidget);
  });

  testWidgets('AC-6.13 "Ödeme ekle" alt sayfasından ödeme kaydedilir; tür, '
      'tutar ve yöntem zorunludur', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Ödeme ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Bu alan zorunludur.'), findsNWidgets(3));

    await tester.tap(find.byType(DropdownButtonFormField<PaymentType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PT dersi').last);
    await tester.pumpAndSettle();
    await tester.enterText(field('Tutar (₺)'), '600,50');
    await tester.tap(find.byType(DropdownButtonFormField<PaymentMethod>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Havale/EFT').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final data = (await firestore.collection('payments').get()).docs.single
        .data();
    expect(data['type'], 'pt');
    expect(data['amount'], 600.5);
    expect(data['method'], 'transfer');
    expect(data['memberId'], 'u1');
    expect(find.text('600,50 ₺'), findsOneWidget);
    expect(find.text('Ödeme kaydedildi.'), findsOneWidget);
  });

  testWidgets('AC-6.13 iptal edilen ödeme silinmez; üstü çizili ve "İptal '
      'edildi" etiketiyle görünür', (tester) async {
    final id = await addPayment(1500, DateTime(2027, 1, 5));
    await pumpScreen(tester);

    await tester.tap(find.widgetWithText(TextButton, 'İptal et'));
    await tester.pumpAndSettle();
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'İptal et'),
    );
    // Neden zorunludur.
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(
      find.text('İptal nedeni en az 5 karakter olmalıdır.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'Yanlış üyeye girildi',
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    final data = (await firestore.collection('payments').doc(id).get()).data()!;
    expect(data['status'], 'voided');
    expect(data['amount'], 1500);
    expect((await firestore.collection('payments').get()).docs, hasLength(1));

    final amount = tester.widget<Text>(find.text('1.500,00 ₺'));
    expect(amount.style!.decoration, TextDecoration.lineThrough);
    final chip = tester.widget<StatusChip>(
      find.descendant(
        of: find.byType(PaymentTile),
        matching: find.byType(StatusChip),
      ),
    );
    expect(chip.label, 'İptal edildi');
    expect(
      find.textContaining('İptal nedeni: Yanlış üyeye girildi'),
      findsOneWidget,
    );
    // İptal edilen ödemede yeniden "İptal et" düğmesi yoktur.
    expect(find.widgetWithText(TextButton, 'İptal et'), findsNothing);
  });
}
