// P-6.5 – Üye detayı ekranı testi (AC-6.11, AC-6.12)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/screens/gym/member_detail_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/membership/membership_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final today = MembershipUtils.startOfDay(DateTime.now());
  DateTime start(int offset) => today.add(Duration(days: offset));
  DateTime end(int offset) =>
      MembershipUtils.endOfDay(today.add(Duration(days: offset)));

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedGym(firestore);
    await seedMember(firestore, 'u1', 'Ali Kaya');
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

  Finder action(String label) => find.widgetWithText(OutlinedButton, label);
  Future<Map<String, dynamic>> membership(String id) async =>
      (await firestore.collection('memberships').doc(id).get()).data()!;
  List<String> chips(WidgetTester tester) => [
    for (final chip in tester.widgetList<StatusChip>(find.byType(StatusChip)))
      chip.label,
  ];

  testWidgets('AC-6.12 üyeliği olmayan üyede yalnızca "Üyelik ver" görünür', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Ali Kaya'), findsOneWidget);
    expect(find.text('u1@ornek.com'), findsOneWidget);
    expect(chips(tester), ['Üyeliği yok']);
    expect(find.widgetWithText(FilledButton, 'Üyelik ver'), findsOneWidget);
    for (final label in [
      'Yenile',
      'Dondur',
      'Devam ettir',
      'Hatırlat',
      'İptal et',
    ]) {
      expect(action(label), findsNothing, reason: label);
    }
    expect(action('Antrenör yap'), findsOneWidget);
  });

  testWidgets('AC-6.12 etkin üyelikte Yenile, Dondur ve İptal et görünür; '
      'bitişine 7 günden fazla varken Hatırlat görünmez', (tester) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-5),
      end: end(24),
    );
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-40),
      end: end(-6),
      status: 'expired',
      packageName: 'Eski Paket',
    );
    await pumpScreen(tester);

    expect(chips(tester), ['Etkin', 'Süresi doldu']);
    expect(find.text('25 gün kaldı'), findsOneWidget);
    expect(action('Yenile'), findsOneWidget);
    expect(action('Dondur'), findsOneWidget);
    expect(action('İptal et'), findsOneWidget);
    expect(action('Hatırlat'), findsNothing);
    expect(action('Devam ettir'), findsNothing);
    expect(find.text('Üyelik ver'), findsNothing);
    // Önceki üyelik geçmişte listelenir.
    expect(find.text('Geçmiş üyelikler'), findsOneWidget);
    expect(find.text('Eski Paket'), findsOneWidget);
  });

  testWidgets('AC-6.15 bitişine 7 gün ya da az kalan üyelikte Hatırlat '
      'görünür; ikinci hatırlatma 24 saat uyarısı verir', (tester) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-26),
      end: end(3),
    );
    await pumpScreen(tester);
    expect(chips(tester), ['Yakında bitecek']);

    await tester.tap(action('Hatırlat'));
    await tester.pumpAndSettle();
    expect(find.text('Hatırlatma gönderildi.'), findsOneWidget);
    expect(
      (await firestore.collection('notifications').get()).docs,
      hasLength(1),
    );

    await tester.tap(action('Hatırlat'));
    await tester.pumpAndSettle();
    expect(
      find.text('Bu üyeye son 24 saat içinde hatırlatma gönderildi.'),
      findsOneWidget,
    );
    expect(
      (await firestore.collection('notifications').get()).docs,
      hasLength(1),
    );
  });

  testWidgets('AC-6.11 üyelik dondurulur ve devam ettirilir; dondurulmuş '
      'üyelikte Devam ettir ve İptal et görünür', (tester) async {
    final id = await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-5),
      end: end(24),
    );
    await pumpScreen(tester);

    await tester.tap(action('Dondur'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Kalan dondurma hakkı: 30 gün.'),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Dondur'),
      ),
    );
    await tester.pumpAndSettle();

    expect((await membership(id))['status'], 'frozen');
    expect(chips(tester), ['Dondurulmuş']);
    expect(action('Devam ettir'), findsOneWidget);
    expect(action('İptal et'), findsOneWidget);
    expect(action('Dondur'), findsNothing);
    expect(action('Yenile'), findsNothing);

    await tester.tap(action('Devam ettir'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Devam ettir'),
      ),
    );
    await tester.pumpAndSettle();

    final data = await membership(id);
    expect(data['status'], 'active');
    // Aynı gün devam ettirildi: en az 1 gün sayılır.
    expect(data['frozenDaysUsed'], 1);
    expect(chips(tester), ['Etkin']);
  });

  testWidgets('AC-6.11 dondurma hakkı sıfır olan salonda dondurma uyarı '
      'verir', (tester) async {
    await seedGym(firestore, freezeMaxDays: 0);
    final id = await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-5),
      end: end(24),
    );
    await pumpScreen(tester);

    await tester.tap(action('Dondur'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Dondur'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bu üyeliğin dondurma hakkı kalmadı.'), findsOneWidget);
    expect((await membership(id))['status'], 'active');
  });

  testWidgets('AC-6.12 üyelik nedensiz iptal edilemez; nedenle iptalden sonra '
      'durum cancelled olur', (tester) async {
    final id = await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-5),
      end: end(24),
    );
    await pumpScreen(tester);

    await tester.tap(action('İptal et'));
    await tester.pumpAndSettle();
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'İptal et'),
    );
    // Nedensiz
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(
      find.text('İptal nedeni en az 5 karakter olmalıdır.'),
      findsOneWidget,
    );
    expect((await membership(id))['status'], 'active');

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'Üye başka şehre taşındı',
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    final data = await membership(id);
    expect(data['status'], 'cancelled');
    expect(data['cancelReason'], 'Üye başka şehre taşındı');
    expect(find.text('Üyelik iptal edildi.'), findsOneWidget);
    // İptal edilen üyelik geçmişe düşer; üyeye yeniden üyelik verilebilir.
    expect(chips(tester), ['Üyeliği yok', 'İptal edildi']);
    expect(find.widgetWithText(FilledButton, 'Üyelik ver'), findsOneWidget);
  });
}
