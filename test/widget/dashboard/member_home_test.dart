// P-13.2 – Üye ana sayfası testi (AC-13.6, AC-13.7, AC-13.9, AC-13.15)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/appointment.dart';
import 'package:yenifit/providers/appointment/member_appointments_providers.dart';
import 'package:yenifit/screens/member/member_home_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/dashboard_card.dart';
import 'package:yenifit/widgets/notification_bell.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final now = DateTime.now();
  DateTime daysFromNow(int days, {bool endOfDay = false}) => endOfDay
      ? DateTime(now.year, now.month, now.day + days, 23, 59, 59, 999)
      : DateTime(now.year, now.month, now.day + days);

  setUpAll(() => initializeDateFormatting('tr_TR'));

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 34,
    });
  });

  Future<void> addProgram() async {
    await firestore.collection('workout_programs').doc('pr1').set({
      'gymId': 'g1',
      'trainerId': 't1',
      'trainerName': 'Deniz Antrenör',
      'memberId': 'u1',
      'memberName': 'Ali Kaya',
      'title': 'Başlangıç',
      'goal': 'muscle_gain',
      'daysPerWeek': 2,
      'startDate': Timestamp.fromDate(daysFromNow(-10)),
      'status': 'active',
    });
    for (final (order, name) in [
      (0, 'Squat'),
      (1, 'Leg Press'),
      (2, 'Lunge'),
    ]) {
      await firestore.collection('program_exercises').add({
        'programId': 'pr1',
        'gymId': 'g1',
        'trainerId': 't1',
        'memberId': 'u1',
        'dayNumber': 1,
        'dayTitle': 'Bacak Günü',
        'orderIndex': order,
        'exerciseId': 'e$order',
        'exerciseName': name,
        'muscleGroup': 'legs',
        'sets': 3,
        'reps': '12',
        'restSeconds': 60,
      });
    }
  }

  Future<void> addAnnouncement(
    String id,
    String title,
    DateTime publishedAt, {
    bool isPinned = false,
    String audience = 'all',
  }) {
    return firestore.collection('announcements').doc(id).set({
      'gymId': 'g1',
      'title': title,
      'body': 'Duyurunun metni burada yazar.',
      'audience': audience,
      'isPinned': isPinned,
      'publishedAt': Timestamp.fromDate(publishedAt),
      'createdBy': 'sahip1',
      'createdByName': 'Salon Sahibi',
    });
  }

  Future<void> pumpHome(
    WidgetTester tester, {
    String uid = 'u1',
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
              mockUser: MockUser(uid: uid, email: '$uid@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
          ...extra.cast(),
        ],
        child: const MaterialApp(home: MemberHomeScreen()),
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

  testWidgets('AC-13.7 salonsuz üye ana sayfada salon seçme çağrısını görür', (
    tester,
  ) async {
    await firestore.collection('users').doc('yeni').set({
      'email': 'yeni@ornek.com',
      'fullName': 'Yeni Üye',
      'fullNameLower': 'yeni üye',
      'role': 'member',
      'isActive': true,
    });
    await pumpHome(tester, uid: 'yeni');

    expect(find.text('Henüz bir salona bağlı değilsiniz'), findsOneWidget);
    expect(find.text('Salonunuzu seçerek başlayın.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Salon seç'), findsOneWidget);
    expect(
      find.text('Salon sahibi misiniz? Salon başvurusu yapın'),
      findsOneWidget,
    );
    // Kartlar yoktur; üst çubukta uygulamanın adı ve zil vardır.
    expect(find.byType(DashboardCard), findsNothing);
    expect(find.text('YeniFit'), findsOneWidget);
    expect(find.byType(NotificationBell), findsOneWidget);
  });

  testWidgets('AC-13.7 salonu olan üye kartlarını görür: üyelik, QR, doluluk, '
      'randevu, antrenman, duyuru', (tester) async {
    await seedMembership(
      firestore,
      id: 'm1',
      memberId: 'u1',
      memberName: 'Ali Kaya',
      start: daysFromNow(-10),
      end: daysFromNow(20, endOfDay: true),
    );
    await seedAppointment(
      firestore,
      start: daysFromNow(1).add(const Duration(hours: 10)),
      status: 'approved',
    );
    await addProgram();
    await addAnnouncement(
      'eski',
      'Eski duyuru',
      daysFromNow(-9),
      isPinned: true,
    );
    await addAnnouncement('yeni', 'Bayram tatili', daysFromNow(-1));
    await addAnnouncement(
      'antrenor',
      'Antrenör toplantısı',
      daysFromNow(0),
      audience: 'trainers',
    );
    await pumpHome(tester);

    // Üst çubuk: salonun adı ve zil.
    expect(find.text('Güç Spor'), findsOneWidget);
    expect(find.byType(NotificationBell), findsOneWidget);
    expect(find.text('Merhaba, Ali'), findsOneWidget);
    expect(cardTitles(tester), [
      'Üyelik',
      'Doluluk',
      'Sıradaki randevu',
      'Bugünün antrenmanı',
      'Son duyuru',
    ]);
    expect(find.widgetWithText(FilledButton, 'QR kodum'), findsOneWidget);

    expect(inCard('Üyelik', find.text('Aylık')), findsOneWidget);
    // Kalan gün tam güne yukarı yuvarlanır: 20 gün sonraki günün sonuna
    // kadar geçerli üyelik için 21 (BR-MBR-08).
    expect(inCard('Üyelik', find.text('21 gün kaldı')), findsOneWidget);
    expect(
      inCard('Üyelik', find.widgetWithText(StatusChip, 'Etkin')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('expiring-soon')), findsNothing);
    expect(inCard('Doluluk', find.text('34 / 100')), findsOneWidget);
    expect(
      inCard('Doluluk', find.widgetWithText(StatusChip, 'Sakin')),
      findsOneWidget,
    );
    expect(
      inCard('Sıradaki randevu', find.text('Deniz Antrenör')),
      findsOneWidget,
    );
    expect(
      inCard('Sıradaki randevu', find.widgetWithText(StatusChip, 'Onaylandı')),
      findsOneWidget,
    );
    expect(
      inCard('Bugünün antrenmanı', find.text('Bacak Günü')),
      findsOneWidget,
    );
    expect(
      inCard('Bugünün antrenmanı', find.text('3 egzersiz')),
      findsOneWidget,
    );
    // En yeni, üyenin görebildiği duyuru; sabitleme dikkate alınmaz.
    expect(inCard('Son duyuru', find.text('Bayram tatili')), findsOneWidget);
  });

  testWidgets('AC-13.9 üyeliği olmayan üye kartta uyarıyı görür; üyelik '
      'verilince kart yenileme gerektirmeden güncellenir', (tester) async {
    await pumpHome(tester);

    expect(
      find.text('Etkin üyeliğiniz yok. Üyelik için salon yönetimine başvurun.'),
      findsOneWidget,
    );
    expect(find.text('Yaklaşan randevunuz yok'), findsOneWidget);
    expect(find.text('Etkin programınız yok'), findsOneWidget);
    expect(find.text('Henüz duyuru yok'), findsOneWidget);

    // Beş gün sonraki günün sonunda biten üyelik verilir (kalan gün: 6).
    await seedMembership(
      firestore,
      memberId: 'u1',
      memberName: 'Ali Kaya',
      start: daysFromNow(-25),
      end: daysFromNow(5, endOfDay: true),
      packageName: 'Üç Aylık',
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Etkin üyeliğiniz yok'), findsNothing);
    expect(inCard('Üyelik', find.text('Üç Aylık')), findsOneWidget);
    // Bitişe 7 gün ya da az kaldıysa kalan gün uyarı rengiyle gösterilir.
    expect(find.byKey(const ValueKey('expiring-soon')), findsOneWidget);
    expect(inCard('Üyelik', find.text('6 gün kaldı')), findsOneWidget);
    expect(
      inCard('Üyelik', find.widgetWithText(StatusChip, 'Yakında bitecek')),
      findsOneWidget,
    );

    // Doluluk canlıdır.
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 90,
    });
    await tester.pumpAndSettle();
    expect(inCard('Doluluk', find.text('90 / 100')), findsOneWidget);
    expect(
      inCard('Doluluk', find.widgetWithText(StatusChip, 'Yoğun')),
      findsOneWidget,
    );
  });

  testWidgets('AC-13.6 bir kart hata verdiğinde diğer kartlar çalışmaya '
      'devam eder', (tester) async {
    await seedMembership(
      firestore,
      memberId: 'u1',
      memberName: 'Ali Kaya',
      start: daysFromNow(-10),
      end: daysFromNow(20, endOfDay: true),
    );
    await addAnnouncement('d1', 'Bayram tatili', daysFromNow(-1));
    await pumpHome(
      tester,
      extra: [
        // Randevu kartının verisi yüklenemez.
        myAppointmentsProvider.overrideWith(
          (ref) => Stream<List<Appointment>>.error(
            const NetworkFailure('Bağlantı kurulamadı.'),
          ),
        ),
      ],
    );

    // Yalnızca o kartta hata ve "Yeniden dene" görünür.
    expect(
      inCard('Sıradaki randevu', find.text('Bağlantı kurulamadı.')),
      findsOneWidget,
    );
    expect(
      inCard('Sıradaki randevu', find.text('Yeniden dene')),
      findsOneWidget,
    );
    expect(find.text('Yeniden dene'), findsOneWidget);
    // Diğer kartlar verisini gösterir.
    expect(inCard('Üyelik', find.text('Aylık')), findsOneWidget);
    expect(inCard('Doluluk', find.text('34 / 100')), findsOneWidget);
    expect(inCard('Son duyuru', find.text('Bayram tatili')), findsOneWidget);
    expect(find.text('Merhaba, Ali'), findsOneWidget);
    expect(cardTitles(tester), hasLength(5));
  });

  testWidgets('AC-13.6 hedef ekranını açamayan üyeye kart gösterilmez; '
      'salonun kapattığı modülün kartı ve askıdaki salonun bandı', (
    tester,
  ) async {
    // Üye rolünden program okuma yetkisi kaldırılır.
    await firestore.collection('roles').doc('member').update({
      'permissions': [
        for (final code in Permissions.member)
          if (code != Permissions.programReadOwn) code,
      ],
    });
    await firestore.collection('gyms').doc('g1').update({
      'settings.modules.ptAppointments': false,
      'status': 'suspended',
    });
    await pumpHome(tester);

    expect(cardTitles(tester), ['Üyelik', 'Doluluk', 'Son duyuru']);
    expect(
      find.text('Salonunuz geçici olarak askıya alınmıştır.'),
      findsOneWidget,
    );
  });

  for (final size in const [Size(360, 800), Size(840, 600), Size(800, 360)]) {
    testWidgets('AC-13.15 üye ana sayfası ${size.width.round()}×'
        '${size.height.round()} dp ekranda taşmaz', (tester) async {
      await seedMembership(
        firestore,
        memberId: 'u1',
        memberName: 'Ali Kaya',
        start: daysFromNow(-25),
        end: daysFromNow(5, endOfDay: true),
        packageName: 'Yıllık Sınırsız Kurumsal Üyelik Paketi',
      );
      await seedAppointment(
        firestore,
        start: daysFromNow(2).add(const Duration(hours: 9)),
        trainerName: 'Abdurrahman Gazi Karakoçoğlu',
      );
      await addProgram();
      await addAnnouncement(
        'd1',
        'Bayram boyunca salonumuzun çalışma saatleri değişecektir',
        daysFromNow(-1),
      );
      await pumpHome(tester, size: size);

      expect(tester.takeException(), isNull);
      expect(find.text('Merhaba, Ali'), findsOneWidget);
      // 600 dp ve üstünde iki sütun: ilk iki kart yan yanadır.
      final first = tester.getTopLeft(find.byType(DashboardCard).at(0));
      final width = tester.getSize(find.byType(DashboardCard).at(0)).width;
      if (size.width >= 600) {
        expect(width, lessThan(size.width / 2));
      } else {
        expect(width, greaterThan(size.width * 0.8));
      }
      expect(first.dx, greaterThanOrEqualTo(0));
    });
  }

  test('AC-13.7 karşılama metni ad soyadın ilk sözcüğünü kullanır', () {
    expect(greetingFor('Ali Kaya'), 'Merhaba, Ali');
    expect(greetingFor('  Ayşe  Nur Demir '), 'Merhaba, Ayşe');
    expect(greetingFor(''), 'Merhaba');
  });
}
