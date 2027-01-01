// P-10.4 – Takviye planım ekranı testi (AC-10.7 – AC-10.10)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/member/supplement_plan_screen.dart';
import 'package:yenifit/screens/trainer/supplement_plan_editor_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/section_header.dart';

import '../../unit/appointment/appointment_test_data.dart';

const String doctorWarning = 'Takviye kullanmadan önce hekiminize danışın.';

void main() {
  late FakeFirebaseFirestore firestore;

  Map<String, dynamic> planItem(
    String id,
    String name,
    String timing, {
    String? note,
  }) => {
    'supplementId': id,
    'supplementName': name,
    'dosage': 'Günde 1 ölçek',
    'timing': timing,
    'note': ?note,
  };

  Future<void> addPlan(
    String id, {
    String status = 'active',
    String memberId = 'u1',
    List<Map<String, dynamic>>? items,
  }) {
    return firestore.collection('supplement_plans').doc(id).set({
      'gymId': 'g1',
      'trainerId': 't1',
      'trainerName': 'Deniz Antrenör',
      'memberId': memberId,
      'memberName': 'Ali Kaya',
      'title': 'Kas Kazanım Planı',
      'generalNote': 'Bol su için',
      'items':
          items ??
          [
            planItem('s1', 'Whey Protein', 'post_workout'),
            planItem('s2', 'Kreatin', 'morning', note: 'Bol suyla'),
            planItem('s3', 'D Vitamini', 'morning'),
          ],
      'startDate': Timestamp.fromDate(DateTime(2027, 1, 4)),
      'endDate': Timestamp.fromDate(DateTime(2027, 3, 1)),
      'status': status,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await firestore.collection('supplements').doc('s1').set({
      'gymId': 'global',
      'name': 'Whey Protein',
      'nameLower': 'whey protein',
      'category': 'protein',
      'defaultDosage': 'Günde 1 ölçek',
      'warnings': 'Süt alerjisi olanlar kullanmamalıdır.',
      'isActive': true,
      'createdBy': 'admin1',
    });
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 4800);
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
        child: const MaterialApp(home: MemberSupplementPlanScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('AC-10.9 etkin plan yokken boş durum ve hekim uyarısı görünür', (
    tester,
  ) async {
    // Arşivlenmiş ve başkasına ait planlar üyenin etkin planı değildir.
    await addPlan('eski', status: 'archived');
    await addPlan('baskasi', memberId: 'u2');
    await pumpScreen(tester);

    expect(find.text('Etkin takviye planınız yok'), findsOneWidget);
    expect(
      find.text('Antrenörünüz plan hazırladığında burada görünür.'),
      findsOneWidget,
    );
    expect(find.text(doctorWarning), findsOneWidget);
  });

  testWidgets('AC-10.7 üye planını kalemler kullanım zamanına göre gruplanmış '
      'olarak görür', (tester) async {
    await addPlan('pl1');
    await pumpScreen(tester);

    expect(find.text(doctorWarning), findsOneWidget);
    expect(find.text('Kas Kazanım Planı'), findsOneWidget);
    expect(find.text('Antrenör: Deniz Antrenör'), findsOneWidget);
    expect(find.text('4 Ocak 2027 – 1 Mart 2027'), findsOneWidget);
    expect(find.text('Bol su için'), findsOneWidget);
    // Gruplar belirtilen sırayla: Sabah, sonra Antrenman sonrası.
    final headers = [
      for (final header in tester.widgetList<SectionHeader>(
        find.byType(SectionHeader),
      ))
        header.title,
    ];
    expect(headers, ['Sabah', 'Antrenman sonrası']);
    final names = [
      for (final card in tester.widgetList<PlanItemCard>(
        find.byType(PlanItemCard),
      ))
        card.item.supplementName,
    ];
    expect(names, ['Kreatin', 'D Vitamini', 'Whey Protein']);
    expect(find.text('Not: Bol suyla'), findsOneWidget);
    // Üye kalemi düzenleyemez.
    expect(find.byTooltip('Düzenle'), findsNothing);
  });

  testWidgets('AC-10.10 uyarı metni olan takviyenin altında katalogdaki güncel '
      'uyarı görünür', (tester) async {
    await addPlan('pl1');
    await pumpScreen(tester);

    expect(
      find.text('Uyarı: Süt alerjisi olanlar kullanmamalıdır.'),
      findsOneWidget,
    );

    // Uyarı kaleme kopyalanmaz: katalogda değişince ekrandaki de değişir.
    await firestore.collection('supplements').doc('s1').update({
      'warnings': 'Günlük miktarı aşmayın.',
    });
    await tester.pumpAndSettle();
    expect(find.text('Uyarı: Günlük miktarı aşmayın.'), findsOneWidget);
    expect(
      find.text('Uyarı: Süt alerjisi olanlar kullanmamalıdır.'),
      findsNothing,
    );
  });

  testWidgets('AC-10.8 antrenör etkin planda dozu değiştirince üyenin ekranı '
      'yenileme gerektirmeden güncellenir', (tester) async {
    await addPlan(
      'pl1',
      items: [planItem('s1', 'Whey Protein', 'post_workout')],
    );
    await pumpScreen(tester);
    expect(find.text('Günde 1 ölçek'), findsOneWidget);

    await firestore.collection('supplement_plans').doc('pl1').update({
      'items': [
        {
          'supplementId': 's1',
          'supplementName': 'Whey Protein',
          'dosage': 'Günde 2 ölçek',
          'timing': 'post_workout',
        },
      ],
    });
    await tester.pumpAndSettle();

    expect(find.text('Günde 2 ölçek'), findsOneWidget);
    expect(find.text('Günde 1 ölçek'), findsNothing);
    expect(find.text(doctorWarning), findsOneWidget);
  });
}
