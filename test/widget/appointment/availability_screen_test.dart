// P-8.2 – Müsaitlik ekranı ve profilin antrenör bölümü testi (AC-8.4, AC-8.17)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/common/profile_screen.dart';
import 'package:yenifit/screens/trainer/availability_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    String uid = 't1',
  }) async {
    tester.view.physicalSize = const Size(1080, 5400);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: uid, email: '$uid@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, dynamic>>> ranges() async => [
    for (final doc
        in (await firestore.collection('trainer_availability').get()).docs)
      doc.data(),
  ];

  testWidgets('AC-8.17 müsaitlik yokken boş durum görünür; eklenen aralık '
      'gününün altında listelenir', (tester) async {
    await pump(tester, const AvailabilityScreen());
    expect(find.text('Müsaitlik tanımlamadınız'), findsOneWidget);
    expect(
      find.text(
        'Üyelerin randevu isteyebilmesi için müsait olduğunuz saatleri ekleyin.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Aralık ekle'));
    await tester.pumpAndSettle();
    // Varsayılan değerler: Pazartesi 09:00–17:00, etkin.
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final saved = (await ranges()).single;
    expect(saved['trainerId'], 't1');
    expect(saved['gymId'], 'g1');
    expect(saved['weekday'], 1);
    expect(saved['startTime'], '09:00');
    expect(saved['endTime'], '17:00');
    expect(saved['isActive'], isTrue);
    expect(find.text('09:00–17:00'), findsOneWidget);
    expect(
      find.text('Randevular 60 dakikalık dilimler hâlinde açılır.'),
      findsOneWidget,
    );
    for (final day in [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ]) {
      expect(find.text(day), findsOneWidget, reason: day);
    }
    expect(find.text('Müsait değil'), findsNWidgets(6));
  });

  testWidgets('AC-8.4 çakışan aralık kaydedilmez; hata alt sayfada görünür', (
    tester,
  ) async {
    await seedAvailability(firestore, weekday: 1, start: '10:00', end: '12:00');
    await pump(tester, const AvailabilityScreen());

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Aralık ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    expect(
      find.text('Bu aralık, aynı gündeki başka bir aralıkla çakışıyor.'),
      findsOneWidget,
    );
    expect(await ranges(), hasLength(1));
  });

  testWidgets('AC-8.17 aralık kapatılır ve silinir', (tester) async {
    final id = await seedAvailability(
      firestore,
      weekday: 2,
      start: '09:00',
      end: '12:00',
    );
    await pump(tester, const AvailabilityScreen());

    await tester.tap(find.text('09:00–12:00'));
    await tester.pumpAndSettle();
    expect(find.text('Aralığı düzenle'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    var data =
        (await firestore.collection('trainer_availability').doc(id).get())
            .data()!;
    expect(data['isActive'], isFalse);
    expect(find.text('Kapalı'), findsOneWidget);

    await tester.tap(find.text('09:00–12:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Sil'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Sil'),
      ),
    );
    await tester.pumpAndSettle();

    expect(await ranges(), isEmpty);
    expect(find.text('Müsaitlik tanımlamadınız'), findsOneWidget);
  });

  testWidgets('AC-8.17 antrenör profil ekranında tanıtım bilgilerini kaydeder; '
      'altıncı uzmanlık seçilemez', (tester) async {
    await pump(tester, const ProfileScreen());
    expect(find.text('Antrenör profili'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tanıtım yazısı (isteğe bağlı)'),
      'Kuvvet ve mobilite üzerine çalışıyorum.',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Deneyim (yıl)'),
      '8',
    );
    // "Kuvvet" seçili geliyor; dört alan daha seçilir (toplam 5).
    for (final label in ['Yağ yakımı', 'Kas kazanımı', 'Kardiyo', 'Mobilite']) {
      await tester.tap(find.widgetWithText(FilterChip, label));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.widgetWithText(FilterChip, 'Rehabilitasyon'));
    await tester.pumpAndSettle();
    expect(
      find.text('En fazla 5 uzmanlık alanı seçebilirsiniz.'),
      findsOneWidget,
    );

    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Antrenör profilini kaydet'),
    );
    await tester.pumpAndSettle();

    final data =
        (await firestore.collection('trainer_profiles').doc('t1').get())
            .data()!;
    expect(data['bio'], 'Kuvvet ve mobilite üzerine çalışıyorum.');
    expect(data['experienceYears'], 8);
    expect(data['specialties'], [
      'fat_loss',
      'muscle_gain',
      'strength',
      'cardio',
      'mobility',
    ]);
    expect(data['isAcceptingClients'], isFalse);
  });

  testWidgets('AC-8.17 üyenin profil ekranında antrenör bölümü görünmez', (
    tester,
  ) async {
    await pump(tester, const ProfileScreen(), uid: 'u1');

    expect(find.text('Ali Kaya'), findsWidgets);
    expect(find.text('Antrenör profili'), findsNothing);
  });
}
