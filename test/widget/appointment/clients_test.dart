// P-8.7 – Öğrencilerim, öğrenci detayı ve salonun öğrenci yönetimi testi
// (AC-8.15)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/models/trainer_profile.dart';
import 'package:yenifit/screens/common/appointment_tile.dart';
import 'package:yenifit/screens/gym/trainers_screen.dart';
import 'package:yenifit/screens/trainer/client_detail_screen.dart';
import 'package:yenifit/screens/trainer/clients_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  overridesFor(String uid) => [
    firebaseAuthProvider.overrideWithValue(
      MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: uid, email: '$uid@ornek.com'),
      ),
    ),
    firestoreProvider.overrideWithValue(firestore),
  ];

  /// Antrenör olarak S25'i açar; S26 gerçek rotasıyla açılır.
  Future<void> pumpClients(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    addTearDown(tester.view.resetPhysicalSize);
    final router = GoRouter(
      initialLocation: '/trainer/clients',
      routes: [
        GoRoute(
          path: '/trainer/clients',
          builder: (_, _) => const ClientsScreen(),
          routes: [
            GoRoute(
              path: ':memberId',
              builder: (_, state) => ClientDetailScreen(
                memberId: state.pathParameters['memberId']!,
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overridesFor('t1'),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('AC-8.15 öğrenci yokken boş durum görünür', (tester) async {
    await pumpClients(tester);

    expect(find.text('Henüz öğrenciniz yok'), findsOneWidget);
    expect(
      find.text(
        'Bir üyenin randevusunu onayladığınızda o üye öğrenciniz olur.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('AC-8.15 öğrenciler başlangıç tarihiyle listelenir ve ada göre '
      'aranır', (tester) async {
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    await seedClientLink(firestore, memberId: 'u2', memberName: 'Zeynep Ak');
    await pumpClients(tester);

    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('Başlangıç: 5 Ocak 2027'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField), 'zey');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Zeynep Ak'), findsOneWidget);
  });

  testWidgets('AC-8.15 öğrenci detayı açılır; ilişki sonlandırılınca üye '
      'öğrenciler listesinden kalkar', (tester) async {
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    await firestore.collection('users').doc('u1').update({
      'phone': '5321234567',
    });
    await seedAppointment(
      firestore,
      id: 'r1',
      start: DateTime(2027, 1, 10, 9),
      status: 'completed',
    );
    await seedAppointment(
      firestore,
      id: 'r2',
      start: DateTime(2027, 1, 25, 9),
      status: 'approved',
    );
    await pumpClients(tester);

    await tester.tap(find.text('Ali Kaya'));
    await tester.pumpAndSettle();

    // Üst bölüm (ad, telefon, başlangıç tarihi) ve dört sekme
    expect(find.text('5 Ocak 2027 tarihinden beri öğrenciniz'), findsOneWidget);
    expect(find.text('5321234567'), findsOneWidget);
    for (final label in ['Program', 'Takviye', 'Ölçümler', 'Randevular']) {
      expect(find.widgetWithText(Tab, label), findsOneWidget, reason: label);
    }
    // Ekran Program sekmesiyle açılır; Randevular sekmesine geçilir.
    // Sekme çubuğu yatay kaydırılır; dokunmadan önce sekme görünür yapılır.
    await tester.ensureVisible(find.widgetWithText(Tab, 'Randevular'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Randevular'));
    await tester.pumpAndSettle();
    // Randevular sekmesi: yeniden eskiye.
    final tiles = tester
        .widgetList<AppointmentTile>(find.byType(AppointmentTile))
        .toList();
    expect(tiles.map((t) => t.appointment.id).toList(), ['r2', 'r1']);

    await tester.tap(find.byType(PopupMenuButton<void>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Öğrenci ilişkisini sonlandır'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Sonlandır'),
      ),
    );
    await tester.pumpAndSettle();

    final link =
        (await firestore.collection('trainer_clients').doc('t1_u1').get())
            .data()!;
    expect(link['status'], 'ended');
    // Öğrenciler listesine dönülür ve üye artık listede yoktur.
    expect(find.text('Henüz öğrenciniz yok'), findsOneWidget);
    expect(find.text('Ali Kaya'), findsNothing);
  });

  testWidgets('AC-8.15 salon yöneticisi antrenöre öğrenci atar ve ilişkiyi '
      'sonlandırır', (tester) async {
    await seedMember(firestore, 'u2', 'Burak Öz');
    await seedClientLink(firestore, memberId: 'u2', memberName: 'Burak Öz');
    const profile = TrainerProfile(
      id: 't1',
      gymId: 'g1',
      userId: 't1',
      fullName: 'Deniz Antrenör',
      fullNameLower: 'deniz antrenör',
      specialties: [],
      experienceYears: 4,
      isAcceptingClients: true,
      isActive: true,
    );
    tester.view.physicalSize = const Size(1080, 4200);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overridesFor('sahip1'),
        child: const MaterialApp(
          home: Scaffold(body: TrainerDetailSheet(trainer: profile)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Öğrencileri'), findsOneWidget);
    expect(find.text('Burak Öz'), findsOneWidget);

    // Öğrenci ata
    await tester.tap(find.widgetWithText(OutlinedButton, 'Öğrenci ata'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ali');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Kaya'));
    await tester.pumpAndSettle();

    final created =
        (await firestore.collection('trainer_clients').doc('t1_u1').get())
            .data()!;
    expect(created['status'], 'active');
    expect(created['source'], 'assigned');
    expect(created['createdBy'], 'sahip1');
    expect(find.text('Ali Kaya'), findsOneWidget);

    // İlişkiyi sonlandır (Burak Öz)
    await tester.tap(
      find.widgetWithText(TextButton, 'İlişkiyi sonlandır').last,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Sonlandır'),
      ),
    );
    await tester.pumpAndSettle();

    final ended =
        (await firestore.collection('trainer_clients').doc('t1_u2').get())
            .data()!;
    expect(ended['status'], 'ended');
    expect(find.text('Burak Öz'), findsNothing);
  });
}
