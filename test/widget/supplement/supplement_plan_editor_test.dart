// P-10.3 – Takviye planı düzenleyici ve Takviye sekmesi testi
// (AC-10.5, AC-10.9)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/common/catalog_supplements_tab.dart';
import 'package:yenifit/screens/trainer/client_supplement_plans_tab.dart';
import 'package:yenifit/screens/trainer/supplement_plan_editor_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/appointment/appointment_test_data.dart';

const String doctorWarning = 'Takviye kullanmadan önce hekiminize danışın.';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addSupplement(String id, String name, {bool isActive = true}) {
    return firestore.collection('supplements').doc(id).set({
      'gymId': 'global',
      'name': name,
      'nameLower': name.toLowerCase(),
      'category': 'protein',
      'defaultDosage': 'Günde 1 ölçek',
      'isActive': isActive,
      'createdBy': 'admin1',
    });
  }

  Future<void> addPlan(
    String id, {
    String status = 'active',
    String title = 'Kas Kazanım Planı',
    DateTime? start,
    int itemCount = 1,
  }) {
    return firestore.collection('supplement_plans').doc(id).set({
      'gymId': 'g1',
      'trainerId': 't1',
      'trainerName': 'Deniz Antrenör',
      'memberId': 'u1',
      'memberName': 'Ali Kaya',
      'title': title,
      'items': [
        for (var i = 0; i < itemCount; i++)
          {
            'supplementId': 's1',
            'supplementName': 'Whey Protein',
            'dosage': 'Günde 1 ölçek',
            'timing': i == 0 ? 'post_workout' : 'morning',
          },
      ],
      'startDate': Timestamp.fromDate(start ?? DateTime(2027, 1, 4)),
      'status': status,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    await addSupplement('s1', 'Whey Protein');
    await addSupplement('s2', 'Kreatin');
    await addSupplement('s3', 'Eski Ürün', isActive: false);
  });

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1080, 6000);
    addTearDown(tester.view.resetPhysicalSize);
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
        ],
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, dynamic>>> plans() async => [
    for (final doc
        in (await firestore.collection('supplement_plans').get()).docs)
      doc.data(),
  ];

  /// "Kalem ekle" → katalogdan seç → kullanım zamanını seç → kaydet.
  Future<void> addItem(
    WidgetTester tester,
    String supplement,
    String timing,
  ) async {
    await tester.tap(find.widgetWithText(OutlinedButton, 'Kalem ekle'));
    await tester.pumpAndSettle();
    // Aynı ad plandaki kalemde ve kategori çipinde de geçebilir; seçicideki
    // katalog satırına dokunulur.
    await tester.tap(find.widgetWithText(SupplementTile, supplement));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kullanım zamanı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(timing).last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet').last);
    await tester.pumpAndSettle();
  }

  testWidgets('AC-10.5 kalemsiz plan kaydedilemez: "Plana en az bir takviye '
      'ekleyin."', (tester) async {
    await pump(
      tester,
      const SupplementPlanEditorScreen(memberId: 'u1', planId: 'new'),
    );
    // AC-10.9: hekim uyarısı her zaman görünür.
    expect(find.text(doctorWarning), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Plan başlığı'),
      'Kas Kazanım Planı',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Plana en az bir takviye ekleyin.'), findsOneWidget);
    expect(await plans(), isEmpty);
  });

  testWidgets('AC-10.5 kalem eklenip plan kaydedilir: plan etkin oluşur ve '
      'üyeye bildirim gider; aynı kalem ikinci kez eklenemez', (tester) async {
    await pump(
      tester,
      const SupplementPlanEditorScreen(memberId: 'u1', planId: 'new'),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Plan başlığı'),
      'Kas Kazanım Planı',
    );

    // Seçicide pasif takviye yoktur.
    await tester.tap(find.widgetWithText(OutlinedButton, 'Kalem ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Whey Protein'), findsOneWidget);
    expect(find.text('Eski Ürün'), findsNothing);
    await tester.tap(find.text('Whey Protein'));
    await tester.pumpAndSettle();
    // Doz, katalogdaki önerilen dozla dolu gelir; kullanım zamanı zorunludur.
    expect(
      tester
          .widget<TextFormField>(find.widgetWithText(TextFormField, 'Doz'))
          .controller!
          .text,
      'Günde 1 ölçek',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet').last);
    await tester.pumpAndSettle();
    expect(find.text('Bu alan zorunludur.'), findsOneWidget);
    await tester.tap(find.text('Kullanım zamanı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Antrenman sonrası').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet').last);
    await tester.pumpAndSettle();

    expect(find.byType(PlanItemCard), findsOneWidget);
    expect(find.text('Günde 1 ölçek • Antrenman sonrası'), findsOneWidget);
    expect(find.text('Kalemler (1/10)'), findsOneWidget);

    // Aynı takviye aynı zamanla ikinci kez eklenemez; farklı zamanla eklenir.
    await addItem(tester, 'Whey Protein', 'Antrenman sonrası');
    expect(
      find.text('Bu takviye aynı kullanım zamanıyla zaten planda var.'),
      findsOneWidget,
    );
    expect(find.byType(PlanItemCard), findsOneWidget);
    await addItem(tester, 'Kreatin', 'Sabah');
    expect(find.byType(PlanItemCard), findsNWidgets(2));

    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final saved = (await plans()).single;
    expect(saved['status'], 'active');
    expect(saved['title'], 'Kas Kazanım Planı');
    expect(saved['memberId'], 'u1');
    expect(saved['trainerId'], 't1');
    expect(
      (saved['items'] as List)
          .map((i) => '${i['supplementName']}/${i['timing']}')
          .toList(),
      ['Whey Protein/post_workout', 'Kreatin/morning'],
    );
    final notification = (await firestore.collection('notifications').get())
        .docs
        .single
        .data();
    expect(notification['type'], 'supplement_plan_assigned');
    expect(notification['userId'], 'u1');
    // Kaydedilen planda "Arşivle" görünür; uyarı bandı yerinde durur.
    expect(find.widgetWithText(OutlinedButton, 'Arşivle'), findsOneWidget);
    expect(find.text(doctorWarning), findsOneWidget);
  });

  testWidgets('AC-10.9 etkin planda doz değiştirilir ve plan arşivlenir; '
      'arşivlenmiş plan salt okunurdur', (tester) async {
    await addPlan('pl1');
    await pump(
      tester,
      const SupplementPlanEditorScreen(memberId: 'u1', planId: 'pl1'),
    );
    expect(find.text(doctorWarning), findsOneWidget);
    expect(find.text('Günde 1 ölçek • Antrenman sonrası'), findsOneWidget);

    await tester.tap(find.byTooltip('Düzenle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Doz'),
      'Günde 2 ölçek',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    var data = (await firestore.collection('supplement_plans').doc('pl1').get())
        .data()!;
    expect((data['items'] as List).single['dosage'], 'Günde 2 ölçek');
    expect(data['status'], 'active');

    await tester.tap(find.widgetWithText(OutlinedButton, 'Arşivle'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Arşivle'),
      ),
    );
    await tester.pumpAndSettle();

    data = (await firestore.collection('supplement_plans').doc('pl1').get())
        .data()!;
    expect(data['status'], 'archived');
    expect(find.text('Bu plan arşivlendi; değiştirilemez.'), findsOneWidget);
    expect(find.text('Kalem ekle'), findsNothing);
    expect(find.byTooltip('Düzenle'), findsNothing);
    expect(find.byTooltip('Çıkar'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Kaydet'), findsNothing);
    expect(find.text(doctorWarning), findsOneWidget);
  });

  testWidgets('AC-10.9 ilişkisi sonlanmış üyenin planı gösterilmez; uyarı '
      'bandı yine görünür', (tester) async {
    await addPlan('pl1');
    await firestore.collection('trainer_clients').doc('t1_u1').update({
      'status': 'ended',
    });
    await pump(
      tester,
      const SupplementPlanEditorScreen(memberId: 'u1', planId: 'pl1'),
    );

    expect(find.text('Bu üye artık öğrenciniz değil.'), findsOneWidget);
    expect(find.text('Plan başlığı'), findsNothing);
    expect(find.text(doctorWarning), findsOneWidget);
  });

  testWidgets('AC-10.5 Takviye sekmesi planları etkin olan üstte, kalem '
      'sayısı ve tarih aralığıyla listeler', (tester) async {
    await addPlan(
      'eski',
      status: 'archived',
      title: 'Eski Plan',
      start: DateTime(2026, 10, 1),
    );
    await addPlan('guncel', title: 'Güncel Plan', itemCount: 2);
    await pump(
      tester,
      const Scaffold(body: ClientSupplementPlansTab(memberId: 'u1')),
    );

    expect(find.widgetWithText(OutlinedButton, 'Yeni plan'), findsOneWidget);
    final titles = [
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
        (tile.title! as Text).data,
    ];
    expect(titles, ['Güncel Plan', 'Eski Plan']);
    expect(find.text('2 kalem • Başlangıç: 4 Ocak 2027'), findsOneWidget);
    final chips = [
      for (final chip in tester.widgetList<StatusChip>(find.byType(StatusChip)))
        chip.label,
    ];
    expect(chips, ['Etkin', 'Arşivlendi']);
  });
}
