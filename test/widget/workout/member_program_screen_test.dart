// P-9.4 – Antrenman programım ekranı testi (AC-9.9, AC-9.11)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/member/program_screen.dart';
import 'package:yenifit/screens/trainer/program_editor_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addProgram(
    String id, {
    String status = 'active',
    String title = 'Başlangıç',
  }) {
    return firestore.collection('workout_programs').doc(id).set({
      'gymId': 'g1',
      'trainerId': 't1',
      'trainerName': 'Deniz Antrenör',
      'memberId': 'u1',
      'memberName': 'Ali Kaya',
      'title': title,
      'goal': 'muscle_gain',
      'daysPerWeek': 2,
      'startDate': Timestamp.fromDate(DateTime(2027, 1, 4)),
      'endDate': Timestamp.fromDate(DateTime(2027, 3, 1)),
      'status': status,
    });
  }

  Future<DocumentReference<Map<String, dynamic>>> addRow(
    String programId,
    int day,
    int order,
    String exercise, {
    String dayTitle = 'Bacak',
    String muscleGroup = 'legs',
    String memberId = 'u1',
    String? note,
    num? weightKg,
  }) {
    return firestore.collection('program_exercises').add({
      'programId': programId,
      'gymId': 'g1',
      'trainerId': 't1',
      'memberId': memberId,
      'dayNumber': day,
      'dayTitle': dayTitle,
      'orderIndex': order,
      'exerciseId': 'e1',
      'exerciseName': exercise,
      'muscleGroup': muscleGroup,
      'sets': 3,
      'reps': '12',
      'restSeconds': 60,
      'weightKg': ?weightKg,
      'note': ?note,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 4200);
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
        child: const MaterialApp(home: MemberProgramScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> rowNames(WidgetTester tester) => [
    for (final card in tester.widgetList<ProgramRowCard>(
      find.byType(ProgramRowCard),
    ))
      card.row.exerciseName,
  ];

  testWidgets('AC-9.9 taslak program üyeye görünmez; yayınlanınca ekranda '
      'belirir', (tester) async {
    await addProgram('p1', status: 'draft');
    await addRow('p1', 1, 0, 'Squat');
    await pumpScreen(tester);

    expect(find.text('Etkin programınız yok'), findsOneWidget);
    expect(
      find.text('Antrenörünüz program hazırladığında burada görünür.'),
      findsOneWidget,
    );

    // Antrenör programı yayınlar.
    await firestore.collection('workout_programs').doc('p1').update({
      'status': 'active',
    });
    await tester.pumpAndSettle();

    expect(find.text('Etkin programınız yok'), findsNothing);
    expect(find.text('Başlangıç'), findsOneWidget);
    expect(rowNames(tester), ['Squat']);
  });

  testWidgets('AC-9.9 etkin programın başlığı, hedefi, antrenörü, tarih '
      'aralığı ve seçilen günün egzersizleri görünür', (tester) async {
    await addProgram('p1');
    await addRow('p1', 1, 1, 'Leg Press');
    await addRow('p1', 1, 0, 'Squat', note: 'Dizler dışarı', weightKg: 42.5);
    await addRow(
      'p1',
      2,
      0,
      'Bench Press',
      dayTitle: 'Göğüs',
      muscleGroup: 'chest',
    );
    // Başka üyenin satırı ekrana gelmez.
    await addRow('p1', 1, 2, 'Başkasının Satırı', memberId: 'u2');
    await pumpScreen(tester);

    expect(find.text('Hedef: Kas kazanımı'), findsOneWidget);
    expect(find.text('Antrenör: Deniz Antrenör'), findsOneWidget);
    expect(find.text('4 Ocak 2027 – 1 Mart 2027'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Gün 1 · Bacak'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Gün 2 · Göğüs'), findsOneWidget);
    // Gün 1'in satırları sırasıyla
    expect(rowNames(tester), ['Squat', 'Leg Press']);
    expect(find.text('3 × 12 • 60 sn dinlenme • 42,5 kg'), findsOneWidget);
    expect(find.text('Not: Dizler dışarı'), findsOneWidget);
    expect(find.text('Bacak'), findsNWidgets(2));
    // Üye satırı düzenleyemez.
    expect(find.byTooltip('Düzenle'), findsNothing);

    // Gün seçici yatay kaydırılır; dokunmadan önce çip görünür yapılır.
    final secondDay = find.widgetWithText(ChoiceChip, 'Gün 2 · Göğüs');
    await tester.ensureVisible(secondDay);
    await tester.pumpAndSettle();
    await tester.tap(secondDay);
    await tester.pumpAndSettle();
    expect(rowNames(tester), ['Bench Press']);
    expect(find.text('Göğüs'), findsOneWidget);
  });

  testWidgets('AC-9.11 antrenör bir satırı değiştirince üyenin ekranı yenileme '
      'gerektirmeden güncellenir', (tester) async {
    await addProgram('p1');
    final row = await addRow('p1', 1, 0, 'Squat');
    await pumpScreen(tester);
    expect(find.text('3 × 12 • 60 sn dinlenme'), findsOneWidget);

    await row.update({'sets': 5, 'reps': '5', 'restSeconds': 180});
    await tester.pumpAndSettle();

    expect(find.text('5 × 5 • 180 sn dinlenme'), findsOneWidget);
    expect(find.text('3 × 12 • 60 sn dinlenme'), findsNothing);

    // Program arşivlenirse ekran boş duruma döner.
    await firestore.collection('workout_programs').doc('p1').update({
      'status': 'archived',
    });
    await tester.pumpAndSettle();
    expect(find.text('Etkin programınız yok'), findsOneWidget);
  });
}
