// P-13.3 – Antrenör ana sayfası testi (AC-13.6, AC-13.14, AC-13.15)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/providers/dashboard/trainer_home_providers.dart';
import 'package:yenifit/screens/trainer/trainer_home_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/dashboard_card.dart';
import 'package:yenifit/widgets/notification_bell.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  setUpAll(() => initializeDateFormatting('tr_TR'));

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(360, 2400),
    List<Object> extra = const [],
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
          ...extra.cast(),
        ],
        child: const MaterialApp(home: TrainerHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> cardTitles(WidgetTester tester) => [
    for (final card in tester.widgetList<DashboardCard>(
      find.byType(DashboardCard),
    ))
      card.title,
  ];

  Finder inCard(String title, Finder matching) => find.descendant(
    of: find.widgetWithText(DashboardCard, title),
    matching: matching,
  );

  /// Günün sonuna yakın iki onaylı randevu, dünden işaretlenmemiş bir onaylı
  /// randevu, yarına iki bekleyen talep ve saati geçmiş bir bekleyen talep.
  Future<void> seedAgenda() async {
    await seedAppointment(
      firestore,
      start: today.add(const Duration(hours: 23, minutes: 59)),
      status: 'approved',
      memberName: 'Zeynep Ak',
      memberId: 'u5',
    );
    await seedAppointment(
      firestore,
      start: today.add(const Duration(hours: 23, minutes: 58)),
      status: 'approved',
      memberName: 'Ali Kaya',
    );
    await seedAppointment(
      firestore,
      start: today.subtract(const Duration(hours: 14)),
      status: 'approved',
      memberName: 'Dünkü Üye',
      memberId: 'u6',
    );
    for (final hour in [34, 35]) {
      await seedAppointment(
        firestore,
        start: today.add(Duration(hours: hour)),
        memberName: 'Talep $hour',
        memberId: 'u$hour',
      );
    }
    await seedAppointment(
      firestore,
      start: today.subtract(const Duration(hours: 30)),
      memberName: 'Eski Talep',
      memberId: 'u7',
    );
    // Başka antrenörün randevusu hiçbir karta girmez.
    await seedAppointment(
      firestore,
      start: today.add(const Duration(hours: 23, minutes: 57)),
      status: 'approved',
      trainerId: 't2',
      memberName: 'Başkasının Üyesi',
      memberId: 'u8',
    );
  }

  testWidgets(
    'AC-13.6 antrenör kartlarını görür: bugünkü randevular, talepler, '
    'öğrenciler, puan, işaretlenmeyi bekleyenler, duyuru',
    (tester) async {
      await seedAgenda();
      await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
      await seedClientLink(firestore, memberId: 'u5', memberName: 'Zeynep Ak');
      await seedClientLink(
        firestore,
        memberId: 'u9',
        memberName: 'Eski Öğrenci',
        status: 'ended',
      );
      await seedAvailability(
        firestore,
        weekday: 1,
        start: '09:00',
        end: '12:00',
      );
      await firestore.collection('announcements').doc('d1').set({
        'gymId': 'g1',
        'title': 'Antrenör toplantısı',
        'body': 'Cuma günü toplantı yapılacaktır.',
        'audience': 'trainers',
        'isPinned': false,
        'publishedAt': Timestamp.fromDate(today),
        'createdBy': 'sahip1',
        'createdByName': 'Salon Sahibi',
      });
      await pumpHome(tester);

      expect(find.text('Güç Spor'), findsOneWidget);
      expect(find.byType(NotificationBell), findsOneWidget);
      expect(find.text('Merhaba, Deniz'), findsOneWidget);
      expect(cardTitles(tester), [
        'Bugünkü randevular',
        'Bekleyen talepler',
        'Etkin öğrenciler',
        'Puanım',
        'İşaretlenmeyi bekleyenler',
        'Son duyuru',
      ]);
      // Bugünün onaylı randevuları saat sırasıyla.
      final summary = tester.widget<TodayAppointmentsSummary>(
        find.byType(TodayAppointmentsSummary),
      );
      expect(summary.appointments.map((a) => a.memberName).toList(), [
        'Ali Kaya',
        'Zeynep Ak',
      ]);
      expect(inCard('Bugünkü randevular', find.text('23:58')), findsOneWidget);
      // Saati geçmiş talep sayılmaz.
      expect(inCard('Bekleyen talepler', find.text('2')), findsOneWidget);
      expect(inCard('Etkin öğrenciler', find.text('2')), findsOneWidget);
      expect(
        inCard('Puanım', find.text('Henüz değerlendirme yok')),
        findsOneWidget,
      );
      expect(
        inCard('İşaretlenmeyi bekleyenler', find.text('1')),
        findsOneWidget,
      );
      expect(
        inCard('Son duyuru', find.text('Antrenör toplantısı')),
        findsOneWidget,
      );
      // Müsaitliği tanımlı antrenöre bant gösterilmez.
      expect(find.text(TrainerHomeScreen.noAvailabilityMessage), findsNothing);
    },
  );

  testWidgets('AC-13.6 müsaitlik tanımlamamış antrenöre bilgi bandı, veri '
      'yokken boş metinler ve puan özeti görünür', (tester) async {
    for (final (id, rating) in [('r1', 5), ('r2', 4), ('r3', 4)]) {
      await firestore.collection('trainer_reviews').doc(id).set({
        'gymId': 'g1',
        'trainerId': 't1',
        'memberId': 'u1',
        'memberName': 'Ali Kaya',
        'appointmentId': id,
        'rating': rating,
      });
    }
    await pumpHome(tester);

    expect(
      find.text(
        'Müsaitlik saatlerinizi tanımlayın; üyeler ancak o zaman randevu '
        'isteyebilir.',
      ),
      findsOneWidget,
    );
    expect(find.text('Bugün onaylı randevunuz yok'), findsOneWidget);
    expect(inCard('Bekleyen talepler', find.text('0')), findsOneWidget);
    expect(inCard('Etkin öğrenciler', find.text('0')), findsOneWidget);
    expect(inCard('İşaretlenmeyi bekleyenler', find.text('0')), findsOneWidget);
    expect(inCard('Puanım', find.text('4,3')), findsOneWidget);
    expect(inCard('Puanım', find.text('3 değerlendirme')), findsOneWidget);
    expect(find.text('Henüz duyuru yok'), findsOneWidget);

    // Yeni talep gelince sayı yenileme gerektirmeden artar.
    await seedAppointment(
      firestore,
      start: today.add(const Duration(hours: 40)),
      memberName: 'Yeni Talep',
    );
    await tester.pumpAndSettle();
    expect(inCard('Bekleyen talepler', find.text('1')), findsOneWidget);
  });

  testWidgets('AC-13.14 antrenör rolünden client.manage_own yetkisi '
      'kaldırılınca "Etkin öğrenciler" kartı görünmez', (tester) async {
    await pumpHome(tester);
    expect(cardTitles(tester), contains('Etkin öğrenciler'));

    await firestore.collection('roles').doc('trainer').update({
      'permissions': [
        for (final code in trainerRolePermissions)
          if (code != Permissions.clientManageOwn) code,
      ],
    });
    await tester.pumpAndSettle();

    expect(cardTitles(tester), [
      'Bugünkü randevular',
      'Bekleyen talepler',
      'Puanım',
      'İşaretlenmeyi bekleyenler',
      'Son duyuru',
    ]);
  });

  testWidgets('AC-13.6 sayım kartı hata verdiğinde diğer kartlar çalışır; '
      'salon randevu modülünü kapattıysa randevu kartları gösterilmez', (
    tester,
  ) async {
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    await pumpHome(
      tester,
      extra: [
        trainerPendingRequestCountProvider.overrideWith(
          (ref) =>
              Future<int>.error(const NetworkFailure('Bağlantı kurulamadı.')),
        ),
      ],
    );

    expect(
      inCard('Bekleyen talepler', find.text('Bağlantı kurulamadı.')),
      findsOneWidget,
    );
    expect(find.text('Yeniden dene'), findsOneWidget);
    expect(inCard('Etkin öğrenciler', find.text('1')), findsOneWidget);
    expect(inCard('İşaretlenmeyi bekleyenler', find.text('0')), findsOneWidget);

    await firestore.collection('gyms').doc('g1').update({
      'settings.modules.ptAppointments': false,
      'status': 'suspended',
    });
    await tester.pumpAndSettle();
    expect(cardTitles(tester), ['Etkin öğrenciler', 'Puanım', 'Son duyuru']);
    expect(
      find.text('Salonunuz geçici olarak askıya alınmıştır.'),
      findsOneWidget,
    );
  });

  for (final size in const [Size(360, 800), Size(840, 600)]) {
    testWidgets('AC-13.15 antrenör ana sayfası ${size.width.round()} dp '
        'genişlikte taşmaz', (tester) async {
      await seedAgenda();
      await pumpHome(tester, size: size);

      expect(tester.takeException(), isNull);
      expect(find.text('Merhaba, Deniz'), findsOneWidget);
    });
  }

  test('AC-13.6 puan bir ondalık basamakla ve virgülle yazılır', () {
    expect(RatingSummaryView.averageText(4.333), '4,3');
    expect(RatingSummaryView.averageText(5), '5,0');
    expect(RatingSummaryView.averageText(3.96), '4,0');
  });
}
