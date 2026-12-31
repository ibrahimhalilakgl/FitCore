// P-8.4 – Antrenör detayından randevu isteme testi (AC-8.7, AC-8.8)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/utils/date_utils.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/screens/member/trainer_detail_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final today = MembershipUtils.startOfDay(DateTime.now());
  final tomorrow = DateTime(today.year, today.month, today.day + 1);

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await seedMembership(
      firestore,
      id: 'm1',
      memberId: 'u1',
      start: today.subtract(const Duration(days: 5)),
      end: MembershipUtils.endOfDay(today.add(const Duration(days: 24))),
    );
    await seedAvailability(
      firestore,
      weekday: tomorrow.weekday,
      start: '09:00',
      end: '12:00',
    );
  });

  Future<void> pumpDetail(WidgetTester tester) async {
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
        child: const MaterialApp(home: TrainerDetailScreen(trainerId: 't1')),
      ),
    );
    await tester.pumpAndSettle();
    final chip = find.widgetWithText(
      ChoiceChip,
      AppDateUtils.dayChip(tomorrow),
    );
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  testWidgets('AC-8.7 saat seçilince onay alt sayfası açılır; "Randevu iste" '
      'randevuyu oluşturur ve saat listeden kalkar', (tester) async {
    await pumpDetail(tester);
    expect(find.widgetWithText(OutlinedButton, '10:00'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, '10:00'));
    await tester.pumpAndSettle();
    expect(find.text('10:00–11:00'), findsOneWidget);
    expect(find.text('60 dakika'), findsOneWidget);
    expect(find.text(AppDateUtils.date(tomorrow)), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Not (isteğe bağlı)'),
      'Dizimde hassasiyet var',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Randevu iste'));
    await tester.pumpAndSettle();

    final appointment = (await firestore.collection('appointments').get())
        .docs
        .single
        .data();
    expect(appointment['status'], 'pending');
    expect(appointment['trainerId'], 't1');
    expect(appointment['memberId'], 'u1');
    expect(appointment['memberNote'], 'Dizimde hassasiyet var');
    expect(
      (await firestore.collection('appointment_slots').get()).docs,
      hasLength(1),
    );
    expect(
      find.text('Randevu talebiniz antrenöre gönderildi.'),
      findsOneWidget,
    );
    // Kilit canlı dinlendiği için alınan saat listeden kendiliğinden kalkar.
    expect(find.widgetWithText(OutlinedButton, '10:00'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, '09:00'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '11:00'), findsOneWidget);
  });

  testWidgets('AC-8.8 talep reddedilirse neden alt sayfada görünür', (
    tester,
  ) async {
    // Antrenör yeni öğrenci almıyor ve üye onun öğrencisi değil.
    await firestore.collection('trainer_profiles').doc('t1').update({
      'isAcceptingClients': false,
    });
    await pumpDetail(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, '09:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Randevu iste'));
    await tester.pumpAndSettle();

    expect(
      find.text('Bu antrenör şu anda yeni öğrenci kabul etmiyor.'),
      findsOneWidget,
    );
    expect((await firestore.collection('appointments').get()).docs, isEmpty);
    expect(
      (await firestore.collection('appointment_slots').get()).docs,
      isEmpty,
    );
  });
}
