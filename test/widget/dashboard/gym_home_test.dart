// P-13.4 – Salon ana sayfası testi (AC-13.6, AC-13.10, AC-13.11, AC-13.15)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/providers/dashboard/gym_home_providers.dart';
import 'package:yenifit/screens/gym/gym_home_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/dashboard_card.dart';
import 'package:yenifit/widgets/notification_bell.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/appointment/appointment_test_data.dart';
import '../../unit/dashboard/report_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime endOfDayIn(int days) =>
      DateTime(now.year, now.month, now.day + days, 23, 59, 59, 999);

  setUpAll(() => initializeDateFormatting('tr_TR'));

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 34,
    });
  });

  Future<void> addPackage() =>
      firestore.collection('membership_packages').doc('p1').set({
        'gymId': 'g1',
        'name': 'Aylık',
        'durationDays': 30,
        'price': 1500,
        'isActive': true,
      });

  Future<void> addVisit(String id, DateTime checkInAt) =>
      firestore.collection('gym_visits').doc(id).set(visit(checkInAt).toMap());

  Future<void> addPayment(
    String id,
    double amount,
    DateTime paidAt, {
    PaymentStatus status = PaymentStatus.completed,
  }) => firestore
      .collection('payments')
      .doc(id)
      .set(payment(paidAt, amount, status: status).toMap());

  /// Bir üyesi geçerli, bir üyesi yakında bitecek üyelikli; yedi üyesi
  /// üyeliksiz bir salon.
  Future<void> seedBusyGym() async {
    await addPackage();
    await seedMember(firestore, 'u2', 'Ayşe Demir');
    for (var index = 3; index <= 9; index++) {
      await seedMember(firestore, 'u$index', 'Bekleyen $index');
    }
    await seedMembership(
      firestore,
      id: 'm1',
      memberId: 'u1',
      memberName: 'Ali Kaya',
      start: today.subtract(const Duration(days: 10)),
      end: endOfDayIn(20),
    );
    await seedMembership(
      firestore,
      id: 'm2',
      memberId: 'u2',
      memberName: 'Ayşe Demir',
      start: today.subtract(const Duration(days: 28)),
      end: endOfDayIn(2),
    );
    for (final (id, minutes) in [('v1', 1), ('v2', 2), ('v3', 3)]) {
      await addVisit(id, today.add(Duration(minutes: minutes)));
    }
    await addVisit('dun', today.subtract(const Duration(hours: 5)));
    final thisMonth = DateTime(now.year, now.month, 1, 0, 1);
    await addPayment('o1', 1500, thisMonth);
    await addPayment('o2', 500, thisMonth);
    await addPayment('iptal', 900, thisMonth, status: PaymentStatus.voided);
    await addPayment('gecenAy', 700, DateTime(now.year, now.month, 0, 12));
  }

  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(360, 3200),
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
              mockUser: MockUser(uid: 'sahip1', email: 'sahip@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
          ...extra.cast(),
        ],
        child: const MaterialApp(home: GymHomeScreen()),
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

  testWidgets(
    'AC-13.6 salon yöneticisi kartlarını görür: içeride, etkin üye, '
    'bugünkü giriş, bu ayın geliri, bekleyenler, bitecekler, hızlı işlemler',
    (tester) async {
      await seedBusyGym();
      await pumpHome(tester);

      expect(find.text('Güç Spor'), findsOneWidget);
      expect(find.byType(NotificationBell), findsOneWidget);
      expect(cardTitles(tester), [
        'İçeride',
        'Etkin üye',
        'Bugünkü giriş',
        'Bu ayın geliri',
        'Üyelik bekleyenler',
        'Yakında bitecekler',
        'Hızlı işlemler',
      ]);
      expect(inCard('İçeride', find.text('34 / 100')), findsOneWidget);
      expect(
        inCard('İçeride', find.widgetWithText(StatusChip, 'Sakin')),
        findsOneWidget,
      );
      expect(inCard('Etkin üye', find.text('2')), findsOneWidget);
      // Dünkü giriş sayılmaz.
      expect(inCard('Bugünkü giriş', find.text('3')), findsOneWidget);
      // İptal edilen ve geçen aya ait ödeme katılmaz.
      expect(inCard('Bu ayın geliri', find.text('2.000,00 ₺')), findsOneWidget);

      // Üyelik bekleyenler: hiç üyeliği olmayan yedi üyeden ilk beşi.
      final waiters = tester
          .widgetList<MemberRowsSummary>(find.byType(MemberRowsSummary))
          .first;
      expect(waiters.rows, hasLength(7));
      expect(
        inCard('Üyelik bekleyenler', find.byType(ListTile)),
        findsNWidgets(5),
      );
      expect(
        inCard('Üyelik bekleyenler', find.text('+2 kişi daha')),
        findsOneWidget,
      );
      expect(
        inCard('Üyelik bekleyenler', find.text('Tümünü gör')),
        findsOneWidget,
      );
      expect(inCard('Üyelik bekleyenler', find.text('Ali Kaya')), findsNothing);
      // Yakında bitecekler: bitişine 7 gün ya da az kalan.
      expect(
        inCard('Yakında bitecekler', find.text('Ayşe Demir')),
        findsOneWidget,
      );
      expect(
        inCard('Yakında bitecekler', find.text('3 gün kaldı')),
        findsOneWidget,
      );
      expect(inCard('Yakında bitecekler', find.text('Ali Kaya')), findsNothing);
      for (final label in ['Giriş-çıkış', 'Üyeler', 'Paketler']) {
        expect(
          inCard('Hızlı işlemler', find.widgetWithText(OutlinedButton, label)),
          findsOneWidget,
        );
      }
      // Paketi olan salona bant gösterilmez.
      expect(find.text(GymHomeScreen.noPackagesMessage), findsNothing);
    },
  );

  testWidgets('AC-13.10 bir üye giriş yapınca "İçeride" ve "Bugünkü giriş" '
      'yenileme gerektirmeden artar', (tester) async {
    await seedBusyGym();
    await pumpHome(tester);
    expect(inCard('Bugünkü giriş', find.text('3')), findsOneWidget);

    // Giriş: kayıt oluşur ve doluluk sayacı bir artar.
    await addVisit('v4', DateTime.now());
    await firestore.collection('gyms').doc('g1').update({
      'currentOccupancy': 35,
    });
    await tester.pumpAndSettle();

    expect(inCard('İçeride', find.text('35 / 100')), findsOneWidget);
    expect(inCard('Bugünkü giriş', find.text('4')), findsOneWidget);
  });

  testWidgets('AC-13.11 ödeme kaydedilip iptal edilince "Bu ayın geliri" önce '
      'artar, sonra azalır', (tester) async {
    await seedBusyGym();
    await pumpHome(tester);
    expect(inCard('Bu ayın geliri', find.text('2.000,00 ₺')), findsOneWidget);

    await addPayment('yeni', 750.5, DateTime.now());
    await tester.pumpAndSettle();
    expect(inCard('Bu ayın geliri', find.text('2.750,50 ₺')), findsOneWidget);

    await firestore.collection('payments').doc('yeni').update({
      'status': 'voided',
    });
    await tester.pumpAndSettle();
    expect(inCard('Bu ayın geliri', find.text('2.000,00 ₺')), findsOneWidget);
  });

  testWidgets('AC-13.6 paketi olmayan salona bilgi bandı ve veri yokken boş '
      'metinler görünür; ekran açılınca süresi dolan üyelik kapatılır', (
    tester,
  ) async {
    // Durumu "active" ama bitişi geçmiş üyelik: BR-MBR-13 ile kapatılır.
    await seedMembership(
      firestore,
      id: 'bitmis',
      memberId: 'u1',
      memberName: 'Ali Kaya',
      start: today.subtract(const Duration(days: 40)),
      end: today.subtract(const Duration(days: 3)),
    );
    await pumpHome(tester);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(
      find.text('Üyelik verebilmek için önce paket tanımlayın.'),
      findsOneWidget,
    );
    // Bitişi geçmiş üyelik etkin sayılmaz.
    expect(inCard('Etkin üye', find.text('0')), findsOneWidget);
    expect(inCard('Bugünkü giriş', find.text('0')), findsOneWidget);
    expect(inCard('Bu ayın geliri', find.text('0,00 ₺')), findsOneWidget);
    // Süresi dolmuş üyeliği olan üye "üyelik bekleyen" değildir.
    expect(find.text('Üyelik bekleyen yok'), findsOneWidget);
    expect(find.text('Yakında bitecek üyelik yok'), findsOneWidget);
    final expired =
        (await firestore.collection('memberships').doc('bitmis').get()).data()!;
    expect(expired['status'], 'expired');

    // Paket tanımlanınca bant kendiliğinden kalkar.
    await addPackage();
    await tester.pumpAndSettle();
    expect(find.text(GymHomeScreen.noPackagesMessage), findsNothing);
  });

  testWidgets('AC-13.6 bir kart hata verdiğinde diğerleri çalışır; yetkisi '
      'olmayan kart ve askıdaki salonun bandı', (tester) async {
    await seedBusyGym();
    // Salon yöneticisi rolünden rapor ve giriş-çıkış yetkileri kaldırılır.
    await firestore.collection('roles').doc('gym_owner').update({
      'permissions': [
        for (final code in Permissions.gym)
          if (code != Permissions.reportViewGym &&
              code != Permissions.visitManage)
            code,
      ],
    });
    await firestore.collection('gyms').doc('g1').update({
      'status': 'suspended',
    });
    await pumpHome(
      tester,
      extra: [
        gymActiveMemberCountProvider.overrideWithValue(
          const AsyncError<int>(
            NetworkFailure('Bağlantı kurulamadı.'),
            StackTrace.empty,
          ),
        ),
      ],
    );

    expect(cardTitles(tester), [
      'Etkin üye',
      'Üyelik bekleyenler',
      'Yakında bitecekler',
      'Hızlı işlemler',
    ]);
    expect(
      inCard('Etkin üye', find.text('Bağlantı kurulamadı.')),
      findsOneWidget,
    );
    expect(find.text('Yeniden dene'), findsOneWidget);
    expect(
      inCard('Yakında bitecekler', find.text('Ayşe Demir')),
      findsOneWidget,
    );
    expect(find.widgetWithText(OutlinedButton, 'Giriş-çıkış'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Üyeler'), findsOneWidget);
    expect(
      find.text('Salonunuz geçici olarak askıya alınmıştır.'),
      findsOneWidget,
    );
  });

  for (final size in const [Size(360, 800), Size(840, 600)]) {
    testWidgets('AC-13.15 salon ana sayfası ${size.width.round()} dp '
        'genişlikte taşmaz', (tester) async {
      await seedBusyGym();
      await seedMember(
        firestore,
        'uzun',
        'Abdurrahman Gazi Karakoçoğlu Yılmaztürk',
      );
      await pumpHome(tester, size: size);

      expect(tester.takeException(), isNull);
      expect(find.byType(DashboardCard), findsWidgets);
    });
  }
}
