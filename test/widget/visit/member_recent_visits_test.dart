// P-7.2 – Üye detayındaki "Son girişler" bölümü testi (AC-7.7)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/gym/member_detail_screen.dart';
import 'package:yenifit/screens/gym/visit_tile.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/membership/membership_test_data.dart';

void main() {
  testWidgets('AC-7.7 üye detayında son girişler yeniden eskiye listelenir; '
      'çıkışı olmayan kayıtta "İçeride" görünür', (tester) async {
    final firestore = FakeFirebaseFirestore();
    await seedGym(firestore);
    await seedMember(firestore, 'u1', 'Ali Kaya');
    Future<void> visit(DateTime checkIn, DateTime? checkOut) {
      return firestore.collection('gym_visits').add({
        'gymId': 'g1',
        'memberId': 'u1',
        'memberName': 'Ali Kaya',
        'membershipId': 'm1',
        'checkInAt': Timestamp.fromDate(checkIn),
        'checkOutAt': checkOut == null ? null : Timestamp.fromDate(checkOut),
        'method': 'qr',
        'autoClosed': false,
        'createdBy': 'sahip1',
      });
    }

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
    expect(find.text('Son girişler'), findsOneWidget);
    expect(find.text('Giriş kaydı yok.'), findsOneWidget);

    await visit(DateTime(2027, 1, 18, 9, 15), DateTime(2027, 1, 18, 10, 40));
    await visit(DateTime(2027, 1, 20, 18, 5), null);
    await tester.pumpAndSettle();

    final tiles = tester.widgetList<VisitTile>(find.byType(VisitTile)).toList();
    expect(tiles.map((t) => t.visit.checkInAt.day).toList(), [20, 18]);
    expect(find.text('18 Ocak 2027'), findsOneWidget);
    expect(find.text('09:15 – 10:40 • 1 sa 25 dk'), findsOneWidget);
    expect(find.text('18:05 –'), findsOneWidget);
    expect(find.text('İçeride'), findsOneWidget);
  });
}
