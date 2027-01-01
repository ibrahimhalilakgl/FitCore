// P-11.2 – Ortak ölçüm görünümü testi (AC-11.6 – AC-11.9)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/measurement_view.dart';

import '../../unit/appointment/appointment_test_data.dart';

const String tooFew = 'Grafik için en az iki ölçüm gerekir.';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addMeasurement(
    String id,
    DateTime date,
    double weight, {
    String recordedBy = 'u1',
    String role = 'member',
    double? bodyFat,
    double? waist,
    String? note,
  }) {
    return firestore.collection('body_measurements').doc(id).set({
      'memberId': 'u1',
      'measuredAt': Timestamp.fromDate(date),
      'weightKg': weight,
      'bodyFatPercent': ?bodyFat,
      'waistCm': ?waist,
      'note': ?note,
      'recordedBy': recordedBy,
      'recordedByRole': role,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
  });

  Future<void> pumpView(
    WidgetTester tester, {
    String uid = 'u1',
    Size size = const Size(360, 2000),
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
        ],
        child: const MaterialApp(
          home: Scaffold(body: MeasurementView(memberId: 'u1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Çizilen grafiğin değerleri, soldan sağa.
  List<double> chartValues(WidgetTester tester) => [
    for (final spot
        in tester
            .widget<LineChart>(find.byType(LineChart))
            .data
            .lineBarsData
            .single
            .spots)
      spot.y,
  ];

  Future<void> selectMetric(WidgetTester tester, String label) async {
    final chip = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  testWidgets('AC-11.6 ölçüm yokken boş durum görünür; üye yalnızca kiloyla '
      'ölçüm ekler ve kayıt geçmişte "Siz" olarak görünür', (tester) async {
    await pumpView(tester);
    expect(find.text('Henüz ölçüm yok'), findsOneWidget);
    expect(
      find.text('İlk ölçümünüzü ekleyerek gelişiminizi takip etmeye başlayın.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Ölçüm ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kilo (kg)'),
      '72,5',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Henüz ölçüm yok'), findsNothing);
    expect(find.byType(MeasurementTile), findsOneWidget);
    expect(find.text('Kaydeden: Siz'), findsOneWidget);
    // Özet kartında ve geçmiş satırında kilo görünür.
    expect(find.text('Son ölçüm'), findsOneWidget);
    expect(find.text('72,5 kg'), findsNWidgets(2));
    final record = (await firestore.collection('body_measurements').get())
        .docs
        .single
        .data();
    expect(record['recordedBy'], 'u1');
    expect(record['recordedByRole'], 'member');
    expect(record.containsKey('bodyFatPercent'), isFalse);
  });

  testWidgets('AC-11.8 tek ölçüm varken grafik yerine bilgi metni görünür', (
    tester,
  ) async {
    await addMeasurement('m1', DateTime(2026, 12, 1), 84.5);
    await pumpView(tester);

    expect(find.text(tooFew), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    expect(find.byType(MeasurementTile), findsOneWidget);
  });

  testWidgets('AC-11.7 ikinci ölçümden sonra grafik çizilir; metrik '
      'değiştirilince grafik değişir', (tester) async {
    await addMeasurement('m1', DateTime(2026, 12, 1), 84.5, bodyFat: 24);
    await pumpView(tester);
    expect(find.byType(LineChart), findsNothing);

    // İkinci ve üçüncü ölçüm eklenince ekran kendiliğinden güncellenir.
    await addMeasurement('m2', DateTime(2026, 12, 15), 82, waist: 92);
    await addMeasurement('m3', DateTime(2027, 1, 1), 80.5, bodyFat: 21.5);
    await tester.pumpAndSettle();

    expect(find.text(tooFew), findsNothing);
    // Noktalar eskiden yeniye dizilir.
    expect(chartValues(tester), [84.5, 82, 80.5]);
    expect(find.text('Kilo (kg)'), findsOneWidget);
    expect(find.text('01.12.2026'), findsOneWidget);
    expect(find.text('01.01.2027'), findsOneWidget);

    // Yağ oranı: değeri olmayan ölçüm atlanır.
    await selectMetric(tester, 'Yağ oranı');
    expect(chartValues(tester), [24, 21.5]);
    expect(find.text('Yağ oranı (%)'), findsOneWidget);

    // Bel yalnızca bir ölçümde girilmiş: grafik yerine bilgi metni.
    await selectMetric(tester, 'Bel');
    expect(find.byType(LineChart), findsNothing);
    expect(find.text(tooFew), findsOneWidget);

    // Geçmiş yeniden eskiye sıralıdır; özet kartı son ölçümü gösterir.
    final dates = [
      for (final tile in tester.widgetList<MeasurementTile>(
        find.byType(MeasurementTile),
      ))
        tile.measurement.measuredAt,
    ];
    expect(dates, [
      DateTime(2027, 1, 1),
      DateTime(2026, 12, 15),
      DateTime(2026, 12, 1),
    ]);
    expect(
      tester
          .widget<MeasurementSummaryCard>(find.byType(MeasurementSummaryCard))
          .measurement
          .weightKg,
      80.5,
    );
    expect(find.text('82 kg • Bel 92 cm'), findsOneWidget);
  });

  for (final size in const [Size(360, 800), Size(840, 600)]) {
    testWidgets('AC-11.7 grafik ${size.width.round()} dp genişlikte taşmadan '
        'çizilir', (tester) async {
      for (var index = 0; index < 8; index++) {
        await addMeasurement(
          'm$index',
          DateTime(2026, 11, 1).add(Duration(days: index * 7)),
          90 - index * 1.3,
          bodyFat: 25 - index * 0.4,
          waist: 100 - index.toDouble(),
          note: 'Haftalık ölçüm notu $index',
        );
      }
      await pumpView(tester, size: size);

      expect(tester.takeException(), isNull);
      expect(find.byType(LineChart), findsOneWidget);
      expect(chartValues(tester), hasLength(8));
      // İlk ve son ölçümün tarihi eksende yazar.
      expect(find.text('01.11.2026'), findsOneWidget);
      expect(find.text('20.12.2026'), findsOneWidget);
      await selectMetric(tester, 'Bacak');
      expect(tester.takeException(), isNull);
      expect(find.text(tooFew), findsOneWidget);
    });
  }

  testWidgets('AC-11.9 antrenörün eklediği ölçümü üye "Antrenörünüz" olarak '
      'görür ve düzenleyemez; kendi ölçümünü siler', (tester) async {
    await addMeasurement('kendi', DateTime(2026, 12, 1), 84.5);
    await addMeasurement(
      'antrenor',
      DateTime(2026, 12, 15),
      82,
      recordedBy: 't1',
      role: 'trainer',
      note: 'Salonda ölçüldü',
    );
    await pumpView(tester);

    expect(find.text('Kaydeden: Antrenörünüz'), findsOneWidget);
    expect(find.text('Kaydeden: Siz'), findsOneWidget);
    expect(find.text('Not: Salonda ölçüldü'), findsOneWidget);
    final tiles = tester
        .widgetList<MeasurementTile>(find.byType(MeasurementTile))
        .toList();
    expect(tiles.map((t) => t.canModify).toList(), [false, true]);
    // Düzenle ve sil yalnızca üyenin kendi kaydında görünür.
    expect(find.byTooltip('Düzenle'), findsOneWidget);
    expect(find.byTooltip('Sil'), findsOneWidget);

    await tester.tap(find.byTooltip('Sil'));
    await tester.pumpAndSettle();
    expect(
      find.text('1 Aralık 2026 tarihli ölçüm kalıcı olarak silinecek.'),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Sil'),
      ),
    );
    await tester.pumpAndSettle();

    final remaining = await firestore.collection('body_measurements').get();
    expect(remaining.docs.single.id, 'antrenor');
    expect(find.text('Ölçüm silindi.'), findsOneWidget);
    expect(find.byTooltip('Düzenle'), findsNothing);
  });

  testWidgets('AC-11.9 antrenör öğrencisinin ölçümlerini görür; üyenin '
      'kaydı "Üye" olarak görünür ve antrenör onu düzenleyemez; eklediği '
      'ölçüm antrenör adına kaydedilir', (tester) async {
    await addMeasurement('uye', DateTime(2026, 12, 1), 84.5);
    await pumpView(tester, uid: 't1');

    expect(find.text('Kaydeden: Üye'), findsOneWidget);
    expect(find.byTooltip('Düzenle'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Ölçüm ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kilo (kg)'),
      '83',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final added = (await firestore.collection('body_measurements').get()).docs
        .firstWhere((doc) => doc.id != 'uye')
        .data();
    expect(added['memberId'], 'u1');
    expect(added['recordedBy'], 't1');
    expect(added['recordedByRole'], 'trainer');
    expect(find.text('Kaydeden: Siz'), findsOneWidget);
    expect(find.byTooltip('Düzenle'), findsOneWidget);
  });

  testWidgets('AC-11.6 antrenörün ekranında boş durum öğrenciye göre yazılır', (
    tester,
  ) async {
    await pumpView(tester, uid: 't1');

    expect(find.text('Henüz ölçüm yok'), findsOneWidget);
    expect(
      find.text(
        'Öğrencinizin ilk ölçümünü ekleyerek gelişimini takip etmeye '
        'başlayın.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ölçüm ekle'), findsOneWidget);
  });
}
