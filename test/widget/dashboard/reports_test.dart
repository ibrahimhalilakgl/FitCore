// P-13.6 – Salon raporları ekranı testi (AC-13.6, AC-13.12, AC-13.15)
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
import 'package:yenifit/core/utils/date_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/membership.dart';
import 'package:yenifit/providers/dashboard/report_providers.dart';
import 'package:yenifit/screens/gym/reports_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/app_date_field.dart';
import 'package:yenifit/widgets/dashboard_card.dart';

import '../../unit/appointment/appointment_test_data.dart';
import '../../unit/dashboard/report_test_data.dart';

const String noRecords = 'Bu aralıkta kayıt yok';

void main() {
  late FakeFirebaseFirestore firestore;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  // Bu ayın ilk günü (bugün ya da öncesi), geçen ayın 15'i, iki ay öncesi.
  final thisMonth = DateTime(now.year, now.month, 1, 10);
  final lastMonth = DateTime(now.year, now.month - 1, 15, 10);
  final twoMonthsAgo = DateTime(now.year, now.month - 2, 20, 10);

  setUpAll(() => initializeDateFormatting('tr_TR'));

  Future<void> addPayment(
    DateTime paidAt,
    double amount, {
    PaymentMethod method = PaymentMethod.cash,
    PaymentStatus status = PaymentStatus.completed,
  }) => firestore
      .collection('payments')
      .add(payment(paidAt, amount, method: method, status: status).toMap());

  Future<void> addMembership(
    String memberId,
    DateTime createdAt, {
    String packageName = 'Aylık',
    double price = 1500,
  }) => firestore.collection('memberships').add({
    ...membership(memberId, packageName: packageName, price: price).toMap(),
    'createdAt': Timestamp.fromDate(createdAt),
  });

  Future<void> addVisit(DateTime checkInAt) =>
      firestore.collection('gym_visits').add(visit(checkInAt).toMap());

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);

    await addPayment(thisMonth, 1500);
    await addPayment(thisMonth, 500, method: PaymentMethod.card);
    await addPayment(thisMonth, 900, status: PaymentStatus.voided);
    await addPayment(lastMonth, 700, method: PaymentMethod.transfer);
    await addPayment(twoMonthsAgo, 300);

    await addMembership('u1', thisMonth);
    await addMembership('u2', thisMonth);
    await addMembership('u3', thisMonth, packageName: 'Yıllık', price: 12000);
    await addMembership('u4', lastMonth, packageName: 'Haftalık', price: 500);

    for (var index = 0; index < 3; index++) {
      await addVisit(thisMonth.add(Duration(minutes: index)));
    }
    await addVisit(lastMonth);
    await addVisit(lastMonth.add(const Duration(hours: 1)));

    for (final (status, trainerId, trainerName) in [
      ('completed', 't1', 'Deniz Antrenör'),
      ('completed', 't1', 'Deniz Antrenör'),
      ('no_show', 't1', 'Deniz Antrenör'),
      ('pending', 't1', 'Deniz Antrenör'),
      ('cancelled', 't2', 'Ayşe Antrenör'),
    ]) {
      await seedAppointment(
        firestore,
        start: thisMonth,
        status: status,
        trainerId: trainerId,
        trainerName: trainerName,
        withLock: false,
      );
    }
    await seedAppointment(
      firestore,
      start: lastMonth,
      status: 'completed',
      withLock: false,
    );
  });

  Future<void> pumpReports(
    WidgetTester tester, {
    Size size = const Size(360, 6000),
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
        child: const MaterialApp(home: GymReportsScreen()),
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

  Future<void> selectPreset(WidgetTester tester, String label) async {
    final chip = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  /// Gelir grafiğinin çubuk değerleri, soldan sağa.
  List<double> revenueBars(WidgetTester tester) => [
    for (final group
        in tester
            .widget<BarChart>(inCard('Gelir', find.byType(BarChart)))
            .data
            .barGroups)
      group.barRods.single.toY,
  ];

  /// Özel aralık formundaki tarihleri seçer ve "Uygula"ya basar.
  Future<void> applyCustomRange(
    WidgetTester tester,
    DateTime start,
    DateTime end,
  ) async {
    tester
        .widgetList<AppDateField>(find.byType(AppDateField))
        .first
        .onChanged(start);
    await tester.pump();
    tester
        .widgetList<AppDateField>(find.byType(AppDateField))
        .last
        .onChanged(end);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Uygula'));
    await tester.pumpAndSettle();
  }

  testWidgets('AC-13.12 rapor ekranı "Bu ay" ile açılır: özet kartları, üç '
      'grafik ve üç tablo', (tester) async {
    await pumpReports(tester);

    expect(find.text('Salon raporları'), findsOneWidget);
    expect(
      find.text(AppDateUtils.range(DateTime(now.year, now.month), today)),
      findsOneWidget,
    );
    expect(cardTitles(tester), [
      'Toplam gelir',
      'Yeni üyelik',
      'Toplam giriş',
      'Tamamlanan randevu',
      'Gelir',
      'Ödeme yöntemine göre gelir',
      'Yeni üyelikler',
      'Pakete göre satış',
      'Girişler',
      'Antrenör başına randevu',
    ]);
    // İptal edilen ödeme gelire katılmaz.
    expect(inCard('Toplam gelir', find.text('2.000,00 ₺')), findsOneWidget);
    expect(inCard('Yeni üyelik', find.text('3')), findsOneWidget);
    expect(inCard('Toplam giriş', find.text('3')), findsOneWidget);
    expect(inCard('Tamamlanan randevu', find.text('2')), findsOneWidget);

    // Gelir ve yeni üyelik çubuk, girişler çizgi grafiktir; ayın ilk günü
    // dolu, diğer günler sıfırdır.
    expect(find.byType(BarChart), findsNWidgets(2));
    expect(find.byType(LineChart), findsOneWidget);
    final bars = revenueBars(tester);
    expect(bars, hasLength(today.day));
    expect(bars.first, 2000);
    expect(bars.skip(1), everyElement(0));

    for (final cell in [
      'Nakit',
      '1.500,00 ₺',
      'Kart',
      '500,00 ₺',
      'Havale/EFT',
      '0,00 ₺',
    ]) {
      expect(
        inCard('Ödeme yöntemine göre gelir', find.text(cell)),
        findsOneWidget,
      );
    }
    // Pakete göre satış: tutarı büyük olan üstte.
    final sales = tester.widget<ReportTable>(
      inCard('Pakete göre satış', find.byType(ReportTable)),
    );
    expect(sales.headers, ['Paket', 'Adet', 'Tutar']);
    expect(sales.rows, [
      ['Yıllık', '1', '12.000,00 ₺'],
      ['Aylık', '2', '3.000,00 ₺'],
    ]);
    final trainers = tester.widget<ReportTable>(
      inCard('Antrenör başına randevu', find.byType(ReportTable)),
    );
    expect(trainers.headers, ['Antrenör', 'Tamamlanan', 'Gelmedi', 'İptal']);
    expect(trainers.rows, [
      ['Ayşe Antrenör', '0', '0', '1'],
      ['Deniz Antrenör', '2', '1', '0'],
    ]);
    expect(find.text(noRecords), findsNothing);
  });

  testWidgets('AC-13.12 ön ayar değişince özet kartları, grafikler ve tablolar '
      'değişir; uzun aralıkta gelir grafiği aylıktır', (tester) async {
    await pumpReports(tester);

    await selectPreset(tester, 'Geçen ay');
    expect(inCard('Toplam gelir', find.text('700,00 ₺')), findsOneWidget);
    expect(inCard('Yeni üyelik', find.text('1')), findsOneWidget);
    expect(inCard('Toplam giriş', find.text('2')), findsOneWidget);
    expect(inCard('Tamamlanan randevu', find.text('1')), findsOneWidget);
    expect(
      tester
          .widget<ReportTable>(
            inCard('Pakete göre satış', find.byType(ReportTable)),
          )
          .rows,
      [
        ['Haftalık', '1', '500,00 ₺'],
      ],
    );
    expect(
      find.text(
        AppDateUtils.range(
          DateTime(now.year, now.month - 1),
          DateTime(now.year, now.month, 0),
        ),
      ),
      findsOneWidget,
    );

    await selectPreset(tester, 'Son 3 ay');
    expect(inCard('Toplam gelir', find.text('3.000,00 ₺')), findsOneWidget);
    expect(inCard('Yeni üyelik', find.text('4')), findsOneWidget);
    expect(inCard('Toplam giriş', find.text('5')), findsOneWidget);
    expect(inCard('Tamamlanan randevu', find.text('3')), findsOneWidget);
    // Üç ay: her ay bir çubuk.
    expect(revenueBars(tester), [300, 700, 2000]);
    expect(
      inCard('Gelir', find.text(AppDateUtils.monthYear(thisMonth))),
      findsOneWidget,
    );
  });

  testWidgets('AC-13.12 özel aralık uygulanır; verisi olmayan aralıkta her '
      'rapor "Bu aralıkta kayıt yok" gösterir', (tester) async {
    await pumpReports(tester);
    await selectPreset(tester, 'Özel aralık');
    // "Uygula"ya basılana kadar raporlar değişmez.
    expect(find.byType(CustomRangeForm), findsOneWidget);
    expect(inCard('Toplam gelir', find.text('2.000,00 ₺')), findsOneWidget);

    final start = DateTime(now.year - 2, 3, 1);
    final end = DateTime(now.year - 2, 3, 20);
    await applyCustomRange(tester, start, end);

    expect(find.text(AppDateUtils.range(start, end)), findsOneWidget);
    expect(find.text(noRecords), findsNWidgets(6));
    expect(find.byType(BarChart), findsNothing);
    expect(find.byType(LineChart), findsNothing);
    expect(inCard('Toplam gelir', find.text('0,00 ₺')), findsOneWidget);
    for (final title in ['Yeni üyelik', 'Toplam giriş', 'Tamamlanan randevu']) {
      expect(inCard(title, find.text('0')), findsOneWidget);
    }

    // Geçen ayı kapsayan özel aralık.
    await applyCustomRange(
      tester,
      DateTime(now.year, now.month - 1, 10),
      DateTime(now.year, now.month - 1, 20),
    );
    expect(inCard('Toplam gelir', find.text('700,00 ₺')), findsOneWidget);
    expect(find.text(noRecords), findsNothing);
  });

  testWidgets('AC-13.12 özel aralıkta bitiş başlangıçtan önce olamaz ve aralık '
      'en fazla bir yıl olabilir', (tester) async {
    await pumpReports(tester);
    await selectPreset(tester, 'Özel aralık');
    final before = tester
        .widget<Text>(find.byKey(const ValueKey('report-range')))
        .data;

    await applyCustomRange(
      tester,
      today.subtract(const Duration(days: 3)),
      today.subtract(const Duration(days: 5)),
    );
    expect(find.text('Bitiş, başlangıçtan sonra olmalıdır.'), findsOneWidget);

    await applyCustomRange(
      tester,
      today.subtract(const Duration(days: 400)),
      today,
    );
    expect(
      find.text('En fazla bir yıllık aralık seçebilirsiniz.'),
      findsOneWidget,
    );
    // Geçersiz aralık uygulanmaz.
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('report-range'))).data,
      before,
    );
    // Tarih seçicide bugünden sonrası seçilemez.
    for (final field in tester.widgetList<AppDateField>(
      find.byType(AppDateField),
    )) {
      expect(field.lastDate, today);
    }
  });

  testWidgets('AC-13.6 bir veri kaynağı okunamazsa yalnızca ona bağlı kartlar '
      'hata gösterir; yetkisi olmayan raporlar gösterilmez', (tester) async {
    await firestore.collection('roles').doc('gym_owner').update({
      'permissions': [
        for (final code in Permissions.gym)
          if (code != Permissions.appointmentManageGym) code,
      ],
    });
    await pumpReports(
      tester,
      extra: [
        reportMembershipsProvider.overrideWith(
          (ref, range) => Future<List<Membership>>.error(
            const ValidationFailure(
              'Seçilen aralık çok geniş; daha kısa bir aralık seçin.',
            ),
          ),
        ),
      ],
    );

    // Randevu yetkisi olmayan kullanıcıya randevu kartı ve raporu gösterilmez.
    expect(cardTitles(tester), isNot(contains('Tamamlanan randevu')));
    expect(cardTitles(tester), isNot(contains('Antrenör başına randevu')));
    // Üyeliklere bağlı üç kart hata gösterir.
    for (final title in [
      'Yeni üyelik',
      'Yeni üyelikler',
      'Pakete göre satış',
    ]) {
      expect(
        inCard(
          title,
          find.text('Seçilen aralık çok geniş; daha kısa bir aralık seçin.'),
        ),
        findsOneWidget,
      );
    }
    expect(find.text('Yeniden dene'), findsNWidgets(3));
    // Diğer raporlar çalışır.
    expect(inCard('Toplam gelir', find.text('2.000,00 ₺')), findsOneWidget);
    expect(inCard('Toplam giriş', find.text('3')), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
  });

  for (final size in const [Size(360, 800), Size(840, 600)]) {
    testWidgets('AC-13.15 rapor ekranı ${size.width.round()} dp genişlikte '
        'taşmaz', (tester) async {
      await pumpReports(tester, size: size);
      expect(tester.takeException(), isNull);

      await selectPreset(tester, 'Son 3 ay');
      expect(tester.takeException(), isNull);
      // 600 dp ve üstünde iki sütun.
      final width = tester.getSize(find.byType(DashboardCard).first).width;
      if (size.width >= 600) {
        expect(width, lessThan(size.width / 2));
      } else {
        expect(width, greaterThan(size.width * 0.8));
      }
    });
  }
}
