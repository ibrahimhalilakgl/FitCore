// P-13.5 – Yönetici ana sayfası testi (AC-13.6, AC-13.13, AC-13.15)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/providers/dashboard/admin_home_providers.dart';
import 'package:yenifit/screens/admin/admin_home_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/dashboard_card.dart';
import 'package:yenifit/widgets/notification_bell.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUpAll(() => initializeDateFormatting('tr_TR'));

  Future<void> addApplication(int index, String status) =>
      firestore.collection('gym_applications').doc('b$index').set({
        'applicantId': 'b$index',
        'applicantName': 'Başvuran $index',
        'applicantEmail': 'b$index@ornek.com',
        'gymName': 'Salon $index',
        'city': 'İzmir',
        'address': 'Adres',
        'phone': '2321234567',
        'status': status,
        'createdAt': Timestamp.fromDate(DateTime(2027, 1, index)),
      });

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    // Bir salon yöneticisi, bir antrenör, bir üye ve etkin bir salon.
    await seedTrainerGym(firestore);
    await seedMember(
      firestore,
      'admin1',
      'Platform Yöneticisi',
      role: 'super_admin',
    );
    await firestore.collection('roles').doc('super_admin').set({
      'name': 'Platform Yöneticisi',
      'description': 'Platform',
      'permissions': Permissions.platform,
      'isSystem': true,
      'sortOrder': 1,
    });
  });

  Future<void> seedPlatform() async {
    await seedMember(firestore, 'u2', 'Ayşe Demir');
    await seedMember(firestore, 'u3', 'Can Öz');
    await firestore.collection('gyms').doc('g2').set({
      'name': 'İkinci Salon',
      'status': 'active',
    });
    await firestore.collection('gyms').doc('g3').set({
      'name': 'Askıdaki Salon',
      'status': 'suspended',
    });
    for (final (index, status) in [
      (1, 'approved'),
      (2, 'rejected'),
      (3, 'approved'),
      (4, 'pending'),
      (5, 'approved'),
      (6, 'pending'),
    ]) {
      await addApplication(index, status);
    }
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
              mockUser: MockUser(uid: 'admin1', email: 'admin@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
          ...extra.cast(),
        ],
        child: const MaterialApp(home: AdminHomeScreen()),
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

  testWidgets('AC-13.13 yönetici ana sayfasındaki sayılar kayıtlarla aynıdır: '
      'başvurular, salonlar, kullanıcılar, role göre dağılım, son başvurular', (
    tester,
  ) async {
    await seedPlatform();
    await pumpHome(tester);

    expect(find.text('YeniFit'), findsOneWidget);
    expect(find.byType(NotificationBell), findsOneWidget);
    expect(cardTitles(tester), [
      'Bekleyen başvurular',
      'Salonlar',
      'Kullanıcılar',
      'Role göre dağılım',
      'Son başvurular',
    ]);
    // Bekleyen başvuru varsa sayı etiketle vurgulanır.
    expect(inCard('Bekleyen başvurular', find.text('2')), findsOneWidget);
    expect(
      inCard(
        'Bekleyen başvurular',
        find.widgetWithText(StatusChip, 'İnceleme bekliyor'),
      ),
      findsOneWidget,
    );
    expect(inCard('Salonlar', find.text('2 etkin')), findsOneWidget);
    expect(inCard('Salonlar', find.text('1 askıda')), findsOneWidget);
    // sahip1, t1, u1, u2, u3, admin1
    expect(inCard('Kullanıcılar', find.text('6')), findsOneWidget);

    // Çubuk grafik: üye, antrenör, salon yöneticisi, platform yöneticisi.
    final chart = tester.widget<BarChart>(find.byType(BarChart));
    expect(
      [for (final group in chart.data.barGroups) group.barRods.single.toY],
      [3, 1, 1, 1],
    );
    final distribution = tester.widget<RoleDistributionChart>(
      find.byType(RoleDistributionChart),
    );
    expect(distribution.counts.total, 6);
    for (final label in [
      'Üye',
      'Antrenör',
      'Salon Yöneticisi',
      'Platform Yöneticisi',
    ]) {
      expect(inCard('Role göre dağılım', find.text(label)), findsOneWidget);
    }

    // En yeni beş başvuru, yeniden eskiye; durum etiketleriyle.
    final latest = tester.widget<LatestApplicationsSummary>(
      find.byType(LatestApplicationsSummary),
    );
    expect(latest.applications.map((a) => a.gymName).toList(), [
      'Salon 6',
      'Salon 5',
      'Salon 4',
      'Salon 3',
      'Salon 2',
    ]);
    expect(inCard('Son başvurular', find.text('Salon 1')), findsNothing);
    expect(
      inCard('Son başvurular', find.text('Başvuran 6 • 6 Ocak 2027')),
      findsOneWidget,
    );
    expect(
      inCard('Son başvurular', find.widgetWithText(StatusChip, 'Bekliyor')),
      findsNWidgets(2),
    );
  });

  testWidgets('AC-13.13 bekleyen başvuru yokken vurgu yoktur; yeni başvuru '
      'gelince sayı yenileme gerektirmeden artar', (tester) async {
    await pumpHome(tester);

    expect(inCard('Bekleyen başvurular', find.text('0')), findsOneWidget);
    expect(find.text('İnceleme bekliyor'), findsNothing);
    expect(find.text('Henüz başvuru yok'), findsOneWidget);
    expect(inCard('Salonlar', find.text('1 etkin')), findsOneWidget);
    expect(inCard('Salonlar', find.text('0 askıda')), findsOneWidget);

    await addApplication(9, 'pending');
    await tester.pumpAndSettle();

    expect(inCard('Bekleyen başvurular', find.text('1')), findsOneWidget);
    expect(find.text('İnceleme bekliyor'), findsOneWidget);
    expect(inCard('Son başvurular', find.text('Salon 9')), findsOneWidget);
  });

  testWidgets('AC-13.6 bir kart hata verdiğinde diğer kartlar çalışmaya '
      'devam eder', (tester) async {
    await seedPlatform();
    await pumpHome(
      tester,
      extra: [
        gymCountsProvider.overrideWith(
          (ref) => Future<GymCounts>.error(
            const NetworkFailure('Bağlantı kurulamadı.'),
          ),
        ),
      ],
    );

    expect(
      inCard('Salonlar', find.text('Bağlantı kurulamadı.')),
      findsOneWidget,
    );
    expect(find.text('Yeniden dene'), findsOneWidget);
    expect(inCard('Bekleyen başvurular', find.text('2')), findsOneWidget);
    expect(inCard('Kullanıcılar', find.text('6')), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
  });

  for (final size in const [Size(360, 800), Size(840, 600)]) {
    testWidgets('AC-13.15 yönetici ana sayfası ${size.width.round()} dp '
        'genişlikte taşmaz', (tester) async {
      await seedPlatform();
      await pumpHome(tester, size: size);

      expect(tester.takeException(), isNull);
      expect(find.byType(DashboardCard), findsWidgets);
    });
  }
}
