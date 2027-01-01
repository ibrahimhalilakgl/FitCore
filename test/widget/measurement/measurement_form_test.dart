// P-11.2 – Ölçüm formu testi (AC-11.4, AC-11.5)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/app_date_field.dart';
import 'package:yenifit/widgets/measurement_view.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  Future<void> pumpView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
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
        child: const MaterialApp(
          home: Scaffold(body: MeasurementView(memberId: 'u1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, dynamic>>> saved() async => [
    for (final doc
        in (await firestore.collection('body_measurements').get()).docs)
      doc.data(),
  ];

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  final save = find.widgetWithText(FilledButton, 'Kaydet');

  /// Ölçüm formunu açar (liste boşken boş durumdaki, doluyken üstteki düğme).
  Future<void> openForm(WidgetTester tester) async {
    await tester.tap(find.text('Ölçüm ekle').first);
    await tester.pumpAndSettle();
  }

  testWidgets('AC-11.4 form kilo girilmeden ya da sınır dışı değerle '
      'gönderilemez; alan altında hata görünür', (tester) async {
    await pumpView(tester);
    await openForm(tester);

    // Kilo zorunludur.
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Bu alan zorunludur.'), findsOneWidget);
    expect(await saved(), isEmpty);

    // Sınır dışı kilo ve sınır dışı isteğe bağlı değerler.
    await tester.enterText(field('Kilo (kg)'), '10');
    await tester.enterText(field('Yağ oranı (%) (isteğe bağlı)'), '80');
    await tester.enterText(field('Kas kütlesi (kg) (isteğe bağlı)'), '200');
    await tester.enterText(field('Bel (cm) (isteğe bağlı)'), '5');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Değer 20 ile 300 arasında olmalıdır.'), findsOneWidget);
    expect(find.text('Değer 2 ile 70 arasında olmalıdır.'), findsOneWidget);
    expect(find.text('Değer 5 ile 150 arasında olmalıdır.'), findsOneWidget);
    expect(find.text('Değer 10 ile 250 arasında olmalıdır.'), findsOneWidget);
    // Sayı olmayan değer de kabul edilmez.
    await tester.enterText(field('Kilo (kg)'), 'yetmiş');
    await tester.pumpAndSettle();
    expect(find.text('Değer 20 ile 300 arasında olmalıdır.'), findsOneWidget);
    expect(await saved(), isEmpty);
  });

  testWidgets('AC-11.4 gelecekteki tarih seçilemez; gelecek tarihli kayıt '
      'düzenlenirken tarih alanının altında hata görünür', (tester) async {
    // Saati ileri bir cihazdan girilmiş kayıt: tarihi gelecekte.
    final future = DateTime.now().add(const Duration(days: 2));
    await firestore.collection('body_measurements').doc('m1').set({
      'memberId': 'u1',
      'measuredAt': Timestamp.fromDate(future),
      'weightKg': 80,
      'recordedBy': 'u1',
      'recordedByRole': 'member',
    });
    await pumpView(tester);

    await tester.tap(find.byTooltip('Düzenle'));
    await tester.pumpAndSettle();
    // Seçicide bugünden sonrası seçilemez.
    final now = DateTime.now();
    final dateField = tester.widget<AppDateField>(find.byType(AppDateField));
    expect(dateField.lastDate, DateTime(now.year, now.month, now.day));
    expect(
      dateField.validator!(now.add(const Duration(days: 1))),
      'Ölçüm tarihi gelecekte olamaz.',
    );
    expect(dateField.validator!(now), isNull);

    await tester.enterText(field('Kilo (kg)'), '79');
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Ölçüm tarihi gelecekte olamaz.'), findsOneWidget);
    expect((await saved()).single['weightKg'], 80);
  });

  testWidgets('AC-11.5 "72,5" ve "72.5" aynı değer olarak kaydedilir', (
    tester,
  ) async {
    await pumpView(tester);

    await openForm(tester);
    await tester.enterText(field('Kilo (kg)'), '72,5');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Ölçüm kaydedildi.'), findsOneWidget);

    await openForm(tester);
    await tester.enterText(field('Kilo (kg)'), '72.5');
    await tester.enterText(field('Bel (cm) (isteğe bağlı)'), '88,4');
    await tester.tap(save);
    await tester.pumpAndSettle();

    final records = await saved();
    expect(records, hasLength(2));
    expect(records.map((r) => r['weightKg']).toSet(), {72.5});
    expect(records.where((r) => r['waistCm'] == 88.4), hasLength(1));
    // Kaydı giren üyenin kendisidir; girilmeyen değerler kayıtta yoktur.
    for (final record in records) {
      expect(record['memberId'], 'u1');
      expect(record['recordedBy'], 'u1');
      expect(record['recordedByRole'], 'member');
      expect(record.containsKey('bodyFatPercent'), isFalse);
      expect(record.containsKey('note'), isFalse);
    }
  });

  testWidgets('AC-11.5 düzenlemede değerler virgüllü gelir; boşaltılan değer '
      'kayıttan silinir', (tester) async {
    await firestore.collection('body_measurements').doc('m1').set({
      'memberId': 'u1',
      'measuredAt': Timestamp.fromDate(DateTime(2026, 12, 20, 9, 30)),
      'weightKg': 74.5,
      'waistCm': 90,
      'note': 'Sabah aç',
      'recordedBy': 'u1',
      'recordedByRole': 'member',
    });
    await pumpView(tester);

    await tester.tap(find.byTooltip('Düzenle'));
    await tester.pumpAndSettle();
    expect(find.text('Ölçümü düzenle'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(field('Kilo (kg)')).controller!.text,
      '74,5',
    );
    await tester.enterText(field('Kilo (kg)'), '73,8');
    await tester.enterText(field('Bel (cm) (isteğe bağlı)'), '');
    await tester.tap(save);
    await tester.pumpAndSettle();

    final record = (await saved()).single;
    expect(record['weightKg'], 73.8);
    expect(record.containsKey('waistCm'), isFalse);
    expect(record['note'], 'Sabah aç');
    // Tarih ve giriliş saati korunur.
    expect(
      record['measuredAt'],
      Timestamp.fromDate(DateTime(2026, 12, 20, 9, 30)),
    );
    expect(record['recordedBy'], 'u1');
  });
}
