// P-6.3 – Üyeler ekranı testi (AC-6.14, AC-6.16)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/screens/gym/members_screen.dart';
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
        child: const MaterialApp(home: MembersScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder chipOf(String name) => find.descendant(
    of: find.widgetWithText(ListTile, name),
    matching: find.byType(StatusChip),
  );
  // Süzgeç çipleri yatay kaydırılır; dokunmadan önce görünür yapılır.
  Future<void> tapFilter(WidgetTester tester, String label) async {
    final chip = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  String statusOf(WidgetTester tester, String name) =>
      tester.widget<StatusChip>(chipOf(name)).label;

  testWidgets('AC-6.16 üye yokken boş durum görünür', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Salonunuza katılan üye yok'), findsOneWidget);
    expect(
      find.text('Kullanıcılar uygulamadan salonunuzu seçerek katılır.'),
      findsOneWidget,
    );
  });

  testWidgets('AC-6.16 satırlar durum etiketiyle listelenir; süzgeç ve arama '
      'yalnızca eşleşen üyeleri gösterir', (tester) async {
    await seedMember(firestore, 'u1', 'Ayşe Etkin');
    await seedMember(firestore, 'u2', 'Burak Bitecek');
    await seedMember(firestore, 'u3', 'Deniz Donuk');
    await seedMember(firestore, 'u4', 'Gül Yok');
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-10),
      end: end(19),
    );
    await seedMembership(
      firestore,
      memberId: 'u2',
      start: start(-27),
      end: end(2),
    );
    await seedMembership(
      firestore,
      memberId: 'u3',
      start: start(-10),
      end: end(19),
      status: 'frozen',
      freezeStart: start(-2),
    );
    await pumpScreen(tester);

    expect(statusOf(tester, 'Ayşe Etkin'), 'Etkin');
    expect(statusOf(tester, 'Burak Bitecek'), 'Yakında bitecek');
    expect(statusOf(tester, 'Deniz Donuk'), 'Dondurulmuş');
    expect(statusOf(tester, 'Gül Yok'), 'Üyeliği yok');
    expect(find.text('Aylık • 20 gün kaldı'), findsOneWidget);
    expect(find.text('Aylık • 3 gün kaldı'), findsOneWidget);

    await tapFilter(tester, 'Dondurulmuş');
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Deniz Donuk'), findsOneWidget);

    await tapFilter(tester, 'Etkin');
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('Gül Yok'), findsNothing);

    await tapFilter(tester, 'Süresi dolmuş');
    expect(find.text('Aramanızla eşleşen kayıt bulunamadı.'), findsOneWidget);

    await tapFilter(tester, 'Tümü');
    await tester.enterText(find.byType(TextField), 'gül');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Gül Yok'), findsOneWidget);
  });

  testWidgets('AC-6.14 bitişi geçmiş active üyelik varken ekran açılınca '
      'üyelik expired olur ve üye "Süresi dolmuş" süzgecinde görünür', (
    tester,
  ) async {
    await seedMember(firestore, 'u1', 'Emre Dolmuş');
    final id = await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-40),
      end: end(-3),
    );
    await pumpScreen(tester);
    // Toplu güncelleme ekranı bekletmeden çalışır; test bitmesini bekler.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final data = (await firestore.collection('memberships').doc(id).get())
        .data()!;
    expect(data['status'], 'expired');
    expect(statusOf(tester, 'Emre Dolmuş'), 'Süresi dolmuş');
    expect(find.text('Aylık • 3 gün önce bitti'), findsOneWidget);

    await tapFilter(tester, 'Süresi dolmuş');
    expect(find.text('Emre Dolmuş'), findsOneWidget);
  });
}
