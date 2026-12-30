// P-6.7 – Üyeliğim ekranı testi (AC-6.3, AC-6.17)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/utils/date_utils.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/screens/gym/member_payments_section.dart';
import 'package:yenifit/screens/member/membership_screen.dart';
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
    await firestore.collection('roles').doc('member').set({
      'name': 'Üye',
      'description': 'Üye',
      'permissions': Permissions.member,
      'isSystem': false,
      'sortOrder': 4,
    });
    await seedMember(firestore, 'u1', 'Ali Kaya');
    await seedMember(firestore, 'u2', 'Başka Üye');
  });

  Future<void> addPayment(
    String memberId,
    num amount,
    DateTime paidAt, {
    String status = 'completed',
  }) {
    return firestore.collection('payments').add({
      'gymId': 'g1',
      'memberId': memberId,
      'memberName': 'Üye',
      'type': 'membership',
      'amount': amount,
      'method': 'card',
      'paidAt': Timestamp.fromDate(paidAt),
      'status': status,
      'createdBy': 'sahip1',
    });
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
              mockUser: MockUser(uid: 'u1', email: 'u1@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: MembershipScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  String remaining(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const ValueKey('membership-remaining-days')))
      .data!;
  List<String> chips(WidgetTester tester) => [
    for (final chip in tester.widgetList<StatusChip>(find.byType(StatusChip)))
      chip.label,
  ];

  testWidgets('AC-6.17 üyeliği olmayan üye boş durumu görür', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Etkin üyeliğiniz yok'), findsOneWidget);
    expect(
      find.text('Üyelik için salonunuzun yönetimine başvurun.'),
      findsOneWidget,
    );
    expect(find.text('Ödeme kaydı yok.'), findsOneWidget);
  });

  testWidgets('AC-6.17 üye yalnızca kendi üyeliğini, geçmişini ve ödemelerini '
      'görür', (tester) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-10),
      end: end(19),
      packageName: 'Aylık',
    );
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-45),
      end: end(-11),
      status: 'expired',
      packageName: 'Deneme Paketi',
    );
    await seedMembership(
      firestore,
      memberId: 'u2',
      start: start(-5),
      end: end(80),
      packageName: 'Başkasının Paketi',
    );
    await addPayment('u1', 1500, start(-10));
    await addPayment('u1', 300, start(-45), status: 'voided');
    await addPayment('u2', 9999, start(-5));
    await pumpScreen(tester);

    // Etkin üyelik kartı
    expect(find.text('Aylık'), findsOneWidget);
    expect(remaining(tester), '20');
    expect(find.text(AppDateUtils.date(start(-10))), findsOneWidget);
    expect(find.text(AppDateUtils.date(end(19))), findsOneWidget);
    expect(chips(tester).first, 'Etkin');
    expect(find.textContaining('gün sonra bitiyor'), findsNothing);
    // Geçmiş
    expect(find.text('Geçmiş üyelikler'), findsOneWidget);
    expect(find.text('Deneme Paketi'), findsOneWidget);
    // Ödemeler: yeniden eskiye, yalnızca kendisininkiler
    final amounts = [
      for (final tile in tester.widgetList<PaymentTile>(
        find.byType(PaymentTile),
      ))
        tile.payment.amount,
    ];
    expect(amounts, [1500, 300]);
    expect(chips(tester), contains('İptal edildi'));
    // Üye ödeme iptal edemez.
    expect(find.widgetWithText(TextButton, 'İptal et'), findsNothing);
    // Başka üyenin kayıtları görünmez.
    expect(find.text('Başkasının Paketi'), findsNothing);
    expect(find.text('9.999,00 ₺'), findsNothing);
  });

  testWidgets('AC-6.17 bitişine 7 gün ya da az kalan üyelikte uyarı bandı '
      'görünür', (tester) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-26),
      end: end(3),
    );
    await pumpScreen(tester);

    expect(find.text('Üyeliğiniz 4 gün sonra bitiyor.'), findsOneWidget);
    expect(remaining(tester), '4');
    expect(chips(tester).first, 'Yakında bitecek');
  });

  testWidgets('AC-6.17 bitiş gününde "Üyeliğiniz bugün bitiyor." yazar', (
    tester,
  ) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-29),
      end: end(0),
    );
    await pumpScreen(tester);

    expect(find.text('Üyeliğiniz bugün bitiyor.'), findsOneWidget);
    expect(remaining(tester), '1');
  });

  testWidgets('AC-6.17 dondurulmuş üyelikte dondurma tarihi ve dondurma '
      'başlangıcındaki kalan gün görünür', (tester) async {
    final frozenAt = start(-4);
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-10),
      end: end(19),
      status: 'frozen',
      freezeStart: frozenAt,
    );
    await pumpScreen(tester);

    expect(
      find.text(
        'Üyeliğiniz ${AppDateUtils.date(frozenAt)} tarihinde donduruldu.',
      ),
      findsOneWidget,
    );
    // Dondurma başlangıcında 24 gün kalmıştı.
    expect(remaining(tester), '24');
    expect(chips(tester).first, 'Dondurulmuş');
  });

  testWidgets('AC-6.3 durumu active ama bitişi geçmiş üyelik etkin '
      'gösterilmez', (tester) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: start(-40),
      end: end(-2),
      packageName: 'Aylık',
    );
    await pumpScreen(tester);

    expect(find.text('Etkin üyeliğiniz yok'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('membership-remaining-days')),
      findsNothing,
    );
    // Kayıt geçmişte "Süresi doldu" olarak listelenir.
    expect(find.text('Aylık'), findsOneWidget);
    expect(chips(tester), ['Süresi doldu']);
  });
}
