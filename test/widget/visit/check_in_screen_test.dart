// P-7.4 – Giriş-çıkış ekranı testi (AC-7.3 – AC-7.6, AC-7.8 – AC-7.10, AC-7.12)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/screens/gym/check_in_screen.dart';
import 'package:yenifit/screens/gym/qr_scanner_view.dart';
import 'package:yenifit/screens/gym/visit_tile.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/membership/membership_test_data.dart';

const String codeAli = 'yenifit:member:u1';
const String codeExpired = 'yenifit:member:u2';
const String codeOtherGym = 'yenifit:member:u3';
const String codeForeign = 'https://ornek.com/kampanya';

/// Kameranın yerine geçen sahte okuyucu: her kod için bir düğme gösterir;
/// düğmeye basmak o kodun okunması demektir.
Widget fakeScanner({
  required ValueChanged<String> onCode,
  required VoidCallback onManualEntry,
}) {
  return Column(
    children: [
      for (final code in [codeAli, codeExpired, codeOtherGym, codeForeign])
        TextButton(onPressed: () => onCode(code), child: Text('tara $code')),
      CameraUnavailable(
        message: QrScannerView.permissionMessage,
        onManualEntry: onManualEntry,
      ),
    ],
  );
}

void main() {
  late FakeFirebaseFirestore firestore;
  final today = MembershipUtils.startOfDay(DateTime.now());
  DateTime end(int offset) =>
      MembershipUtils.endOfDay(today.add(Duration(days: offset)));

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedGym(firestore);
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 0,
    });
    await seedMember(firestore, 'u1', 'Ali Kaya');
    await seedMember(firestore, 'u2', 'Burak Eski');
    await seedMember(firestore, 'u3', 'Canan Öteki', gymId: 'g2');
    await seedMembership(
      firestore,
      id: 'm1',
      memberId: 'u1',
      start: today.subtract(const Duration(days: 10)),
      end: end(19),
    );
    await seedMembership(
      firestore,
      id: 'm2',
      memberId: 'u2',
      start: today.subtract(const Duration(days: 40)),
      end: end(-5),
      status: 'expired',
    );
  });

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
          qrScannerBuilderProvider.overrideWithValue(fakeScanner),
        ],
        child: const MaterialApp(home: CheckInScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scan(WidgetTester tester, String code) async {
    await tester.tap(find.text('tara $code'));
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, dynamic>>> visits() async => [
    for (final doc in (await firestore.collection('gym_visits').get()).docs)
      doc.data(),
  ];
  Future<num> occupancy() async =>
      (await firestore.collection('gyms').doc('g1').get())
              .data()!['currentOccupancy']
          as num;
  String occupancyText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('occupancy-value'))).data!;
  Finder inCard(String text) => find.descendant(
    of: find.byType(VisitResultCard),
    matching: find.text(text),
  );

  testWidgets('AC-7.3 geçerli üyeliği olan üyenin kodu okutulunca giriş kaydı '
      'oluşur, doluluk bir artar ve sonuç kartı üyenin adını gösterir', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(occupancyText(tester), '0 / 100');
    expect(find.byType(VisitResultCard), findsNothing);

    await scan(tester, codeAli);

    final visit = (await visits()).single;
    expect(visit['memberId'], 'u1');
    expect(visit['membershipId'], 'm1');
    expect(visit['method'], 'qr');
    expect(visit['checkOutAt'], isNull);
    expect(await occupancy(), 1);
    expect(inCard('Ali Kaya'), findsOneWidget);
    expect(inCard('Giriş yapıldı'), findsOneWidget);
    expect(inCard('Aylık'), findsOneWidget);
    expect(inCard('20 gün kaldı'), findsOneWidget);
    // Doluluk kartı yenileme gerektirmeden değişir.
    expect(occupancyText(tester), '1 / 100');
    expect(
      tester.widget<StatusChip>(find.byType(StatusChip).first).label,
      'Sakin',
    );
  });

  testWidgets('AC-7.9 aynı kod art arda iki kez okununca tek işlem yapılır', (
    tester,
  ) async {
    await pumpScreen(tester);

    await scan(tester, codeAli);
    await scan(tester, codeAli);

    // İkinci okuma işlenseydi üye hemen çıkış yapmış olurdu.
    final visit = (await visits()).single;
    expect(visit['checkOutAt'], isNull);
    expect(await occupancy(), 1);
    expect(inCard('Giriş yapıldı'), findsOneWidget);
  });

  testWidgets('AC-7.5 süresi dolmuş üyelikte giriş nedeniyle reddedilir; '
      'kayıt oluşmaz', (tester) async {
    await pumpScreen(tester);

    await scan(tester, codeExpired);

    expect(inCard('Burak Eski'), findsOneWidget);
    expect(inCard('Üyeliğinin süresi dolmuş'), findsOneWidget);
    expect(await visits(), isEmpty);
    expect(await occupancy(), 0);
  });

  testWidgets('AC-7.6 başka salonun üyesi ve uygulama dışı kod reddedilir', (
    tester,
  ) async {
    await pumpScreen(tester);

    await scan(tester, codeOtherGym);
    expect(inCard('Bu kullanıcı salonunuzun üyesi değil.'), findsOneWidget);
    // Başka salonun üyesinin adı gösterilmez.
    expect(find.text('Canan Öteki'), findsNothing);

    await scan(tester, codeForeign);
    expect(inCard('Geçersiz QR kod.'), findsOneWidget);
    expect(await visits(), isEmpty);
  });

  testWidgets('AC-7.10 elle giriş ve çıkış aynı sonucu verir; kayıtta method: '
      'manual yazar', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.text('Elle'));
    await tester.pumpAndSettle();
    expect(find.text('Aramak için en az 2 karakter yazın'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'al');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Ali Kaya'), findsOneWidget);
    expect(find.text('Burak Eski'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await tester.pumpAndSettle();
    var visit = (await visits()).single;
    expect(visit['method'], 'manual');
    expect(visit['checkOutAt'], isNull);
    expect(await occupancy(), 1);
    expect(inCard('Giriş yapıldı'), findsOneWidget);

    // Üye içeride: aynı satırın düğmesi "Çıkış yap" olur.
    await tester.tap(find.widgetWithText(FilledButton, 'Çıkış yap'));
    await tester.pumpAndSettle();
    visit = (await visits()).single;
    expect(visit['checkOutAt'], isNotNull);
    expect(await occupancy(), 0);
    expect(inCard('Çıkış yapıldı'), findsOneWidget);
    expect(inCard('Kalış süresi: 0 dk'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);
  });

  testWidgets('AC-7.4 içeridekiler sekmesinden çıkış yapılır; kayıt bugün '
      'sekmesinde kalır', (tester) async {
    await firestore.collection('gym_visits').doc('v1').set({
      'gymId': 'g1',
      'memberId': 'u1',
      'memberName': 'Ali Kaya',
      'membershipId': 'm1',
      'checkInAt': Timestamp.fromDate(
        DateTime.now().subtract(const Duration(minutes: 50)),
      ),
      'checkOutAt': null,
      'method': 'qr',
      'autoClosed': false,
      'createdBy': 'sahip1',
    });
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 1,
    });
    await pumpScreen(tester);

    await tester.tap(find.text('İçeridekiler'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitTile), findsOneWidget);
    expect(find.text('Ali Kaya'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Çıkış yap'));
    await tester.pumpAndSettle();

    final data = (await firestore.collection('gym_visits').doc('v1').get())
        .data()!;
    expect(data['checkOutAt'], isNotNull);
    expect(await occupancy(), 0);
    expect(find.text('İçeride kimse yok'), findsOneWidget);
    expect(find.text('Ali Kaya: Çıkış yapıldı'), findsOneWidget);

    await tester.tap(find.text('Bugün'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitTile), findsOneWidget);
    expect(find.textContaining('50 dk'), findsOneWidget);
  });

  testWidgets('AC-7.8 ekran açılınca doluluk sayacı açık kayıt sayısına '
      'eşitlenir', (tester) async {
    await firestore.collection('gym_visits').add({
      'gymId': 'g1',
      'memberId': 'u1',
      'memberName': 'Ali Kaya',
      'membershipId': 'm1',
      'checkInAt': Timestamp.fromDate(DateTime.now()),
      'checkOutAt': null,
      'method': 'qr',
      'autoClosed': false,
      'createdBy': 'sahip1',
    });
    // Sayaç bir nedenle gerçek sayıdan sapmış.
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 7,
    });
    await pumpScreen(tester);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(await occupancy(), 1);
    expect(occupancyText(tester), '1 / 100');
  });

  testWidgets('AC-7.12 kamera kullanılamadığında açıklama görünür ve "Elle '
      'giriş yap" bağlantısı elle sekmesini açar', (tester) async {
    await pumpScreen(tester);
    expect(
      find.text(
        'QR okutmak için kamera izni gerekiyor. İzin veremiyorsanız elle '
        'giriş yapabilirsiniz.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Elle giriş yap'));
    await tester.pumpAndSettle();

    expect(find.text('Aramak için en az 2 karakter yazın'), findsOneWidget);
    // Sekmeden çıkılınca okuyucu ağaçtan kalkar (kamera kapanır).
    expect(find.text('tara $codeAli'), findsNothing);
  });
}
