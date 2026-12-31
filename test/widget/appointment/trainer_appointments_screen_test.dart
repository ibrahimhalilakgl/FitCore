// P-8.5 – Antrenörün Randevular ekranı testi (AC-8.10, AC-8.11, AC-8.14)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/common/appointment_tile.dart';
import 'package:yenifit/screens/trainer/appointments_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final now = DateTime.now();
  // Saatler tam saate yuvarlanır; kilit anahtarı dakikaya kadar iner.
  DateTime at(Duration offset) {
    final time = now.add(offset);
    return DateTime(time.year, time.month, time.day, time.hour);
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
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
              mockUser: MockUser(uid: 't1', email: 't1@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: TrainerAppointmentsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<String> status(String id) async =>
      (await firestore.collection('appointments').doc(id).get())
              .data()!['status']
          as String;
  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(Tab, label));
    await tester.pumpAndSettle();
  }

  testWidgets('AC-8.10 talep onaylanınca Yaklaşan sekmesine geçer ve öğrenci '
      'ilişkisi kurulur', (tester) async {
    await seedAppointment(
      firestore,
      id: 'r1',
      start: at(const Duration(days: 1)),
      memberNote: 'Dizimde hassasiyet var',
    );
    await pumpScreen(tester);

    expect(find.text('Ali Kaya'), findsOneWidget);
    expect(find.text('Üyenin notu: Dizimde hassasiyet var'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Onayla'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Reddet'), findsOneWidget);
    // Saati gelmemiş randevuda sonuç düğmeleri yoktur.
    expect(find.text('Tamamlandı'), findsNothing);
    expect(find.text('Gelmedi'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Onayla'));
    await tester.pumpAndSettle();

    expect(await status('r1'), 'approved');
    expect(
      (await firestore.collection('trainer_clients').doc('t1_u1').get()).exists,
      isTrue,
    );
    expect(find.text('Bekleyen randevu talebi yok'), findsOneWidget);

    await openTab(tester, 'Yaklaşan');
    expect(find.byType(AppointmentTile), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'İptal et'), findsOneWidget);
    expect(find.text('Tamamlandı'), findsNothing);
  });

  testWidgets('AC-8.11 talep reddedilir; not isteğe bağlıdır', (tester) async {
    await seedAppointment(
      firestore,
      id: 'r1',
      start: at(const Duration(days: 1)),
    );
    await pumpScreen(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Reddet'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Reddet'),
      ),
    );
    await tester.pumpAndSettle();

    expect(await status('r1'), 'rejected');
    expect(
      (await firestore.collection('appointment_slots').get()).docs,
      isEmpty,
    );
    expect(find.text('Talep reddedildi.'), findsOneWidget);
  });

  testWidgets('AC-8.11 yaklaşan randevu nedensiz iptal edilemez', (
    tester,
  ) async {
    await seedAppointment(
      firestore,
      id: 'r1',
      start: at(const Duration(days: 2)),
      status: 'approved',
    );
    await pumpScreen(tester);
    await openTab(tester, 'Yaklaşan');

    await tester.tap(find.widgetWithText(OutlinedButton, 'İptal et'));
    await tester.pumpAndSettle();
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'İptal et'),
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(
      find.text('İptal nedeni en az 5 karakter olmalıdır.'),
      findsOneWidget,
    );
    expect(await status('r1'), 'approved');

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'O gün salonda değilim',
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(await status('r1'), 'cancelled');
    expect(
      (await firestore.collection('appointment_slots').get()).docs,
      isEmpty,
    );
  });

  testWidgets('AC-8.14 saati geçmiş onaylı randevular "İşaretlenmeyi bekliyor" '
      'başlığı altında Tamamlandı ve Gelmedi düğmeleriyle görünür', (
    tester,
  ) async {
    await seedAppointment(
      firestore,
      id: 'geldi',
      start: at(const Duration(hours: -3)),
      status: 'approved',
    );
    await seedAppointment(
      firestore,
      id: 'gelmedi',
      start: at(const Duration(hours: -5)),
      status: 'approved',
      memberId: 'u2',
      memberName: 'Burak Öz',
    );
    await seedAppointment(
      firestore,
      id: 'eski',
      start: at(const Duration(days: -3)),
      status: 'completed',
      memberId: 'u3',
      memberName: 'Canan Er',
    );
    await pumpScreen(tester);
    await openTab(tester, 'Geçmiş');

    expect(find.text('İşaretlenmeyi bekliyor'), findsOneWidget);
    expect(find.byType(AppointmentTile), findsNWidgets(3));
    expect(find.widgetWithText(FilledButton, 'Tamamlandı'), findsNWidgets(2));
    expect(find.widgetWithText(OutlinedButton, 'Gelmedi'), findsNWidgets(2));
    // Saati geçmiş randevu iptal edilemez.
    expect(find.widgetWithText(OutlinedButton, 'İptal et'), findsNothing);

    // En eski bekleyen üsttedir: Burak Öz (5 saat önce).
    await tester.tap(find.widgetWithText(OutlinedButton, 'Gelmedi').first);
    await tester.pumpAndSettle();
    expect(await status('gelmedi'), 'no_show');

    await tester.tap(find.widgetWithText(FilledButton, 'Tamamlandı'));
    await tester.pumpAndSettle();
    expect(await status('geldi'), 'completed');
    expect(find.text('İşaretlenmeyi bekliyor'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('AC-8.11 ekran açılınca saati geçmiş bekleyen talep '
      'kendiliğinden reddedilir', (tester) async {
    await seedAppointment(
      firestore,
      id: 'gecmis',
      start: at(const Duration(hours: -2)),
    );
    await pumpScreen(tester);

    expect(await status('gecmis'), 'rejected');
    final data =
        (await firestore.collection('appointments').doc('gecmis').get())
            .data()!;
    expect(data['responseNote'], 'Süresi içinde yanıtlanmadı');
    expect(find.text('Bekleyen randevu talebi yok'), findsOneWidget);
  });
}
