// P-6.4 – Üyelik ve ödeme formu testi (AC-6.7, AC-6.9)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/utils/date_utils.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/screens/gym/membership_form_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/membership/membership_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final today = MembershipUtils.startOfDay(DateTime.now());
  String endText(DateTime start, int days) =>
      AppDateUtils.date(MembershipUtils.endDateFor(start, days));

  Future<void> addPackage(
    String id,
    String name,
    int days,
    num price, {
    bool isActive = true,
  }) {
    return firestore.collection('membership_packages').doc(id).set({
      'gymId': 'g1',
      'name': name,
      'durationDays': days,
      'price': price,
      'isActive': isActive,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedGym(firestore);
    await seedMember(firestore, 'u1', 'Ali Kaya');
  });

  Future<void> pumpForm(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    addTearDown(tester.view.resetPhysicalSize);
    // Form başarılı kayıttan sonra bir önceki sayfaya döner; bu yüzden bir
    // yönlendiricinin içinde, bir üst sayfanın üzerinde açılır.
    final router = GoRouter(
      initialLocation: '/uye/form',
      routes: [
        GoRoute(
          path: '/uye',
          builder: (_, _) => const Scaffold(body: Text('Üye detayı')),
          routes: [
            GoRoute(
              path: 'form',
              builder: (_, _) => const MembershipFormScreen(memberId: 'u1'),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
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
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  String endDate(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const ValueKey('membership-end-date')))
      .data!;
  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('AC-6.7 etkin paket yoksa form yerine uyarı görünür; pasif paket '
      'seçeneklerde yer almaz', (tester) async {
    await addPackage('p0', 'Eski Kampanya', 90, 3000, isActive: false);
    await pumpForm(tester);

    expect(
      find.text('Üyelik verebilmek için önce etkin bir paket tanımlayın.'),
      findsOneWidget,
    );
    expect(find.text('Üyelik ver'), findsNothing);

    await addPackage('p1', 'Aylık', 30, 1500);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Üyelik ver'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.textContaining('Eski Kampanya'), findsNothing);
    expect(find.textContaining('Aylık — 30 gün'), findsWidgets);
  });

  testWidgets('AC-6.9 paket seçilince bitiş tarihi hesaplanır ve tutar paket '
      'fiyatıyla dolar', (tester) async {
    await addPackage('p1', 'Aylık', 30, 1500);
    await addPackage('p3', 'Üç Aylık', 90, 4000);
    await pumpForm(tester);

    expect(endDate(tester), endText(today, 30));
    expect(
      tester.widget<TextFormField>(field('Tutar (₺)')).controller!.text,
      '1500',
    );

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Üç Aylık — 90 gün').last);
    await tester.pumpAndSettle();

    expect(endDate(tester), endText(today, 90));
    expect(
      tester.widget<TextFormField>(field('Tutar (₺)')).controller!.text,
      '4000',
    );
  });

  testWidgets('AC-6.9 "Ödeme al" kapalıyken ödeme alanları gizlenir ve ödeme '
      'kaydı olmadan üyelik verilir', (tester) async {
    await addPackage('p1', 'Aylık', 30, 1500);
    await pumpForm(tester);
    expect(field('Tutar (₺)'), findsOneWidget);
    expect(find.text('Ödeme yöntemi'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(field('Tutar (₺)'), findsNothing);
    expect(find.text('Ödeme yöntemi'), findsNothing);
    expect(find.textContaining('Not'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Üyelik ver'));
    await tester.pumpAndSettle();

    final membership = (await firestore.collection('memberships').get())
        .docs
        .single
        .data();
    expect(membership['memberId'], 'u1');
    expect(membership['packageName'], 'Aylık');
    expect((await firestore.collection('payments').get()).docs, isEmpty);
    // Kayıttan sonra bir önceki sayfaya dönülür.
    expect(find.text('Üye detayı'), findsOneWidget);
  });

  testWidgets('AC-6.9 "Ödeme al" açıkken yöntem seçilmeden ve sıfır tutarla '
      'kaydedilemez; geçerli bilgilerle üyelik ve ödeme birlikte oluşur', (
    tester,
  ) async {
    await addPackage('p1', 'Aylık', 30, 1500);
    await pumpForm(tester);

    await tester.enterText(field('Tutar (₺)'), '0');
    await tester.tap(find.widgetWithText(FilledButton, 'Üyelik ver'));
    await tester.pumpAndSettle();
    expect(find.text('Tutar sıfırdan büyük olmalıdır.'), findsOneWidget);
    expect(find.text('Bu alan zorunludur.'), findsOneWidget);
    expect((await firestore.collection('memberships').get()).docs, isEmpty);

    await tester.enterText(field('Tutar (₺)'), '1400');
    await tester.tap(find.byType(DropdownButtonFormField<PaymentMethod>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kart').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Üyelik ver'));
    await tester.pumpAndSettle();

    final payment = (await firestore.collection('payments').get()).docs.single
        .data();
    expect(payment['amount'], 1400);
    expect(payment['method'], 'card');
    expect(
      (await firestore.collection('memberships').get()).docs,
      hasLength(1),
    );
    expect(
      (await firestore.collection('notifications').get()).docs,
      hasLength(1),
    );
    expect((await firestore.collection('audit_logs').get()).docs, hasLength(1));
  });

  testWidgets('AC-6.9 yenilemede başlangıç mevcut bitişi izleyen gündür ve '
      'düğme "Üyeliği yenile" olur', (tester) async {
    await addPackage('p1', 'Aylık', 30, 1500);
    final currentEnd = MembershipUtils.endOfDay(
      today.add(const Duration(days: 9)),
    );
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: today.subtract(const Duration(days: 20)),
      end: currentEnd,
    );
    await pumpForm(tester);

    final renewalStart = today.add(const Duration(days: 10));
    expect(find.widgetWithText(FilledButton, 'Üyeliği yenile'), findsOneWidget);
    expect(find.text(AppDateUtils.date(renewalStart)), findsOneWidget);
    expect(endDate(tester), endText(renewalStart, 30));
  });
}
