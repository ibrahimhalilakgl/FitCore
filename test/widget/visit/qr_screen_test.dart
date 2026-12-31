// P-7.3 – QR kodum ve giriş geçmişi ekranı testi (AC-7.14)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/screens/gym/visit_tile.dart';
import 'package:yenifit/screens/member/qr_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/membership/membership_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final today = MembershipUtils.startOfDay(DateTime.now());

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await firestore.collection('roles').doc('member').set({
      'name': 'Üye',
      'description': 'Üye',
      'permissions': Permissions.member,
      'isSystem': false,
      'sortOrder': 4,
    });
    await seedMember(firestore, 'u1', 'Ali Kaya');
  });

  Future<void> addVisit(String memberId, DateTime checkIn, DateTime? checkOut) {
    return firestore.collection('gym_visits').add({
      'gymId': 'g1',
      'memberId': memberId,
      'memberName': 'Üye',
      'membershipId': 'm1',
      'checkInAt': Timestamp.fromDate(checkIn),
      'checkOutAt': checkOut == null ? null : Timestamp.fromDate(checkOut),
      'method': 'qr',
      'autoClosed': false,
      'createdBy': 'sahip1',
    });
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 4200);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: 'u1', email: 'u1@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: QrScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('AC-7.14 QR kodun içeriği oturumdaki üyenin kimliğini taşır; '
      'üyelik ve giriş kaydı yokken uyarı bandı ve boş durum görünür', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Ali Kaya'), findsOneWidget);
    // Kod, "yenifit:member:{uid}" içeriğiyle çizilir.
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.byKey(const ValueKey('yenifit:member:u1')), findsOneWidget);
    expect(
      tester.widget<StatusChip>(find.byType(StatusChip)).label,
      'Üyeliği yok',
    );
    expect(
      find.text('Geçerli üyeliğiniz yok. Girişte reddedilirsiniz.'),
      findsOneWidget,
    );
    expect(find.text('Henüz giriş kaydınız yok'), findsOneWidget);
  });

  testWidgets('AC-7.14 geçerli üyelikte uyarı bandı görünmez; geçmiş yeniden '
      'eskiye listelenir ve çıkışı olmayan kayıtta "İçeride" yazar', (
    tester,
  ) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: today.subtract(const Duration(days: 10)),
      end: MembershipUtils.endOfDay(today.add(const Duration(days: 19))),
    );
    await addVisit(
      'u1',
      DateTime(2027, 1, 18, 9, 15),
      DateTime(2027, 1, 18, 10, 40),
    );
    await addVisit('u1', DateTime(2027, 1, 20, 18, 5), null);
    await addVisit('u2', DateTime(2027, 1, 21, 8), null);
    await pumpScreen(tester);

    expect(
      find.text('Geçerli üyeliğiniz yok. Girişte reddedilirsiniz.'),
      findsNothing,
    );
    expect(find.text('20 gün kaldı'), findsOneWidget);
    final tiles = tester.widgetList<VisitTile>(find.byType(VisitTile)).toList();
    // Yalnızca kendi kayıtları, yeniden eskiye.
    expect(tiles.map((t) => t.visit.checkInAt.day).toList(), [20, 18]);
    expect(find.text('20 Ocak 2027'), findsOneWidget);
    expect(find.text('09:15 – 10:40 • 1 sa 25 dk'), findsOneWidget);
    expect(find.text('İçeride'), findsOneWidget);
    expect(find.text('Daha fazla göster'), findsNothing);
  });

  testWidgets('AC-7.14 dondurulmuş üyelikte de uyarı bandı görünür; geçmiş '
      '"Daha fazla göster" ile sayfalanır', (tester) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: today.subtract(const Duration(days: 10)),
      end: MembershipUtils.endOfDay(today.add(const Duration(days: 19))),
      status: 'frozen',
      freezeStart: today.subtract(const Duration(days: 2)),
    );
    for (var i = 1; i <= 25; i++) {
      await addVisit('u1', DateTime(2026, 12, i, 9), DateTime(2026, 12, i, 10));
    }
    await pumpScreen(tester);

    expect(
      find.text('Geçerli üyeliğiniz yok. Girişte reddedilirsiniz.'),
      findsOneWidget,
    );
    expect(find.byType(VisitTile), findsNWidgets(20));

    // Düğme listenin sonundadır; dokunmadan önce görünür yapılır.
    await tester.ensureVisible(find.text('Daha fazla göster'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daha fazla göster'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitTile), findsNWidgets(25));
    expect(find.text('Daha fazla göster'), findsNothing);
  });
}
