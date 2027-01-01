// P-9.3 – Program düzenleyici ve Program sekmesi testi (AC-9.10, AC-9.14)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/trainer/client_programs_tab.dart';
import 'package:yenifit/screens/trainer/program_editor_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addExercise(String id, String name, String muscleGroup) {
    return firestore.collection('exercises').doc(id).set({
      'gymId': 'global',
      'name': name,
      'nameLower': name.toLowerCase(),
      'muscleGroup': muscleGroup,
      'equipment': 'barbell',
      'difficulty': 'intermediate',
      'isActive': true,
      'createdBy': 'admin1',
    });
  }

  Future<void> addProgram(
    String id, {
    String status = 'draft',
    int daysPerWeek = 2,
    String title = 'Başlangıç',
    DateTime? start,
  }) {
    return firestore.collection('workout_programs').doc(id).set({
      'gymId': 'g1',
      'trainerId': 't1',
      'trainerName': 'Deniz Antrenör',
      'memberId': 'u1',
      'memberName': 'Ali Kaya',
      'title': title,
      'goal': 'muscle_gain',
      'daysPerWeek': daysPerWeek,
      'startDate': Timestamp.fromDate(start ?? DateTime(2027, 1, 4)),
      'status': status,
    });
  }

  Future<void> addRow(
    String programId,
    int day,
    int order,
    String exercise, {
    String dayTitle = 'Bacak',
  }) {
    return firestore.collection('program_exercises').add({
      'programId': programId,
      'gymId': 'g1',
      'trainerId': 't1',
      'memberId': 'u1',
      'dayNumber': day,
      'dayTitle': dayTitle,
      'orderIndex': order,
      'exerciseId': 'e1',
      'exerciseName': exercise,
      'muscleGroup': 'legs',
      'sets': 3,
      'reps': '12',
      'restSeconds': 60,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    await addExercise('e1', 'Squat', 'legs');
    await addExercise('e2', 'Bench Press', 'chest');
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

  Future<String> status(String id) async =>
      (await firestore.collection('workout_programs').doc(id).get())
              .data()!['status']
          as String;
  List<String> rowNames(WidgetTester tester) => [
    for (final card in tester.widgetList<ProgramRowCard>(
      find.byType(ProgramRowCard),
    ))
      card.row.exerciseName,
  ];

  /// "Egzersiz ekle" → katalogdan seç → satır formunu varsayılanlarla kaydet.
  Future<void> addExerciseFromCatalog(WidgetTester tester, String name) async {
    await tester.tap(find.widgetWithText(OutlinedButton, 'Egzersiz ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();
  }

  testWidgets('AC-9.10 bir günü boş program yayınlanamaz; uyarı mesajı '
      'görünür', (tester) async {
    await addProgram('p1');
    await addRow('p1', 1, 0, 'Squat');
    await pump(
      tester,
      const ProgramEditorScreen(memberId: 'u1', programId: 'p1'),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Yayınla'));
    await tester.pumpAndSettle();

    expect(
      find.text('Yayınlamadan önce her güne en az bir egzersiz ekleyin.'),
      findsOneWidget,
    );
    expect(find.byType(AlertDialog), findsNothing);
    expect(await status('p1'), 'draft');
  });

  testWidgets('AC-9.14 program taslak olarak oluşur; egzersiz eklenir, satır '
      'taşınır ve program yayınlanır', (tester) async {
    await pump(
      tester,
      const ProgramEditorScreen(memberId: 'u1', programId: 'new'),
    );
    // Kaydedilmeden egzersiz eklenemez.
    expect(find.text('Egzersiz ekle'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Yayınla'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Kaydet'));
    await tester.pumpAndSettle();
    expect(
      find.text('Başlık 3 ile 60 karakter arasında olmalıdır.'),
      findsOneWidget,
    );
    expect(find.text('Bu alan zorunludur.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Program başlığı'),
      'Tüm Vücut Başlangıç',
    );
    await tester.tap(find.text('Hedef'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kas kazanımı').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 gün'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 gün').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final created =
        (await firestore.collection('workout_programs').get()).docs.single;
    expect(created.data()['status'], 'draft');
    expect(created.data()['title'], 'Tüm Vücut Başlangıç');
    expect(created.data()['daysPerWeek'], 1);
    expect(created.data()['memberId'], 'u1');
    expect(created.data()['trainerId'], 't1');
    expect(find.widgetWithText(ChoiceChip, 'Gün 1'), findsOneWidget);

    // Gün başlığı olmadan egzersiz eklenemez.
    await tester.tap(find.widgetWithText(OutlinedButton, 'Egzersiz ekle'));
    await tester.pumpAndSettle();
    expect(
      find.text('Gün başlığı 2 ile 40 karakter arasında olmalıdır.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Gün başlığı'),
      'Tüm Vücut',
    );
    await addExerciseFromCatalog(tester, 'Squat');
    await addExerciseFromCatalog(tester, 'Bench Press');

    expect(rowNames(tester), ['Squat', 'Bench Press']);
    expect(find.text('3 × 12 • 60 sn dinlenme'), findsNWidgets(2));
    final rows = (await firestore.collection('program_exercises').get()).docs;
    expect(rows, hasLength(2));
    expect(rows.every((doc) => doc.data()['dayTitle'] == 'Tüm Vücut'), isTrue);
    expect(rows.every((doc) => doc.data()['programId'] == created.id), isTrue);

    // İkinci satır yukarı taşınır.
    await tester.tap(find.byTooltip('Yukarı taşı').last);
    await tester.pumpAndSettle();
    expect(rowNames(tester), ['Bench Press', 'Squat']);

    await tester.tap(find.widgetWithText(FilledButton, 'Yayınla'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Yayınla'),
      ),
    );
    await tester.pumpAndSettle();

    expect(await status(created.id), 'active');
    expect(
      (await firestore.collection('notifications').get()).docs,
      hasLength(1),
    );
    // Etkin programda alt çubuk "Arşivle" olur; program düzenlenebilir kalır.
    expect(find.widgetWithText(OutlinedButton, 'Arşivle'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Yayınla'), findsNothing);
    expect(
      find.widgetWithText(OutlinedButton, 'Egzersiz ekle'),
      findsOneWidget,
    );
  });

  testWidgets('AC-9.14 arşivlenmiş programda düzenleme düğmeleri görünmez', (
    tester,
  ) async {
    await addProgram('p1', status: 'archived', daysPerWeek: 1);
    await addRow('p1', 1, 0, 'Squat');
    await pump(
      tester,
      const ProgramEditorScreen(memberId: 'u1', programId: 'p1'),
    );

    expect(rowNames(tester), ['Squat']);
    expect(find.text('Bu program arşivlendi; değiştirilemez.'), findsOneWidget);
    expect(find.text('Egzersiz ekle'), findsNothing);
    expect(find.byTooltip('Düzenle'), findsNothing);
    expect(find.byTooltip('Çıkar'), findsNothing);
    expect(find.byTooltip('Yukarı taşı'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Kaydet'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Yayınla'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Arşivle'), findsNothing);
  });

  testWidgets('AC-9.14 ilişkisi sonlanmış üyenin programı gösterilmez', (
    tester,
  ) async {
    await addProgram('p1');
    await firestore.collection('trainer_clients').doc('t1_u1').update({
      'status': 'ended',
    });
    await pump(
      tester,
      const ProgramEditorScreen(memberId: 'u1', programId: 'p1'),
    );

    expect(find.text('Bu üye artık öğrenciniz değil.'), findsOneWidget);
    expect(find.text('Program başlığı'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Yayınla'), findsNothing);
  });

  testWidgets('AC-9.14 Program sekmesi programları etkin, taslak, arşivlenmiş '
      'sırasıyla listeler', (tester) async {
    await addProgram(
      'arsiv',
      status: 'archived',
      title: 'Eski Program',
      start: DateTime(2026, 10, 1),
    );
    await addProgram(
      'taslak',
      title: 'Hazırlanan Program',
      start: DateTime(2027, 2, 1),
    );
    await addProgram(
      'etkin',
      status: 'active',
      title: 'Güncel Program',
      start: DateTime(2026, 12, 1),
    );
    await pump(tester, const Scaffold(body: ClientProgramsTab(memberId: 'u1')));

    expect(find.widgetWithText(OutlinedButton, 'Yeni program'), findsOneWidget);
    final titles = [
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
        (tile.title! as Text).data,
    ];
    expect(titles, ['Güncel Program', 'Hazırlanan Program', 'Eski Program']);
    final chips = [
      for (final chip in tester.widgetList<StatusChip>(find.byType(StatusChip)))
        chip.label,
    ];
    expect(chips, ['Etkin', 'Taslak', 'Arşivlendi']);
    expect(
      find.text('Kas kazanımı • Başlangıç: 1 Aralık 2026'),
      findsOneWidget,
    );
  });
}
