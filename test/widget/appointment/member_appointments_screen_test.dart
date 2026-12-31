// P-8.6 – Randevularım ekranı testi (AC-8.11, AC-8.13)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/common/appointment_tile.dart';
import 'package:yenifit/screens/member/appointments_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final now = DateTime.now();
  DateTime at(Duration offset) {
    final time = now.add(offset);
    return DateTime(time.year, time.month, time.day, time.hour);
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    // Salonun iptal süresi 12 saat.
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
              mockUser: MockUser(uid: 'u1', email: 'u1@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: MemberAppointmentsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<String> status(String id) async =>
      (await firestore.collection('appointments').doc(id).get())
              .data()!['status']
          as String;

  testWidgets('AC-8.13 yaklaşan randevu yokken boş durum ve "Antrenör bul" '
      'görünür', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Yaklaşan randevunuz yok'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Antrenör bul'), findsOneWidget);
  });

  testWidgets('AC-8.13 iptal süresi içindeki randevuda "İptal et", süresi '
      'geçmiş randevuda "İptal süresi doldu" görünür', (tester) async {
    // 2 gün sonra: iptal edilebilir. 5 saat sonra: iptal süresi (12 saat) geçmiş.
    await seedAppointment(
      firestore,
      id: 'uzak',
      start: at(const Duration(days: 2)),
      status: 'approved',
    );
    await seedAppointment(
      firestore,
      id: 'yakin',
      start: at(const Duration(hours: 5)),
      status: 'approved',
    );
    await pumpScreen(tester);

    final tiles = tester
        .widgetList<AppointmentTile>(find.byType(AppointmentTile))
        .toList();
    // En yakın randevu üsttedir.
    expect(tiles.map((t) => t.appointment.id).toList(), ['yakin', 'uzak']);
    expect(tiles.first.footnote, 'İptal süresi doldu');
    expect(tiles.first.actions, isEmpty);
    expect(tiles.last.footnote, isNull);
    expect(tiles.last.actions, hasLength(1));
    expect(find.text('İptal süresi doldu'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'İptal et'), findsOneWidget);
    expect(find.text('Deniz Antrenör'), findsNWidgets(2));
  });

  testWidgets('AC-8.11 üye randevusunu nedensiz de iptal edebilir; randevu '
      'Geçmiş sekmesine geçer', (tester) async {
    await seedAppointment(
      firestore,
      id: 'r1',
      start: at(const Duration(days: 2)),
    );
    await pumpScreen(tester);
    expect(
      tester.widget<StatusChip>(find.byType(StatusChip)).label,
      'Bekliyor',
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'İptal et'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'İptal et'),
      ),
    );
    await tester.pumpAndSettle();

    expect(await status('r1'), 'cancelled');
    expect(
      (await firestore.collection('appointment_slots').get()).docs,
      isEmpty,
    );
    expect(find.text('Randevu iptal edildi.'), findsOneWidget);
    expect(find.text('Yaklaşan randevunuz yok'), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'Geçmiş'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<StatusChip>(find.byType(StatusChip)).label,
      'İptal edildi',
    );
    // Geçmişteki randevuda işlem düğmesi yoktur.
    expect(find.byType(OutlinedButton), findsNothing);
  });
}
