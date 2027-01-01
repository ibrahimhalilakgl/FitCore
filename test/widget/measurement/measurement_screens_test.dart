// P-11.3 – Ölçümlerim ekranı ve öğrenci detayının Ölçümler sekmesi testi
// (AC-11.6, AC-11.9, AC-11.10)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/member/measurements_screen.dart';
import 'package:yenifit/screens/trainer/client_detail_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/measurement_view.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addMeasurement(
    String id,
    String memberId,
    DateTime date,
    double weight, {
    String? recordedBy,
    String role = 'member',
  }) {
    return firestore.collection('body_measurements').doc(id).set({
      'memberId': memberId,
      'measuredAt': Timestamp.fromDate(date),
      'weightKg': weight,
      'recordedBy': recordedBy ?? memberId,
      'recordedByRole': role,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
    await seedMember(firestore, 'u2', 'Ayşe Demir');
    await seedClientLink(firestore, memberId: 'u1', memberName: 'Ali Kaya');
    await addMeasurement('a1', 'u1', DateTime(2026, 12, 1), 84.5);
    await addMeasurement('a2', 'u1', DateTime(2026, 12, 15), 82);
    await addMeasurement('b1', 'u2', DateTime(2026, 12, 10), 61);
  });

  Future<void> pump(WidgetTester tester, String uid, Widget screen) async {
    tester.view.physicalSize = const Size(1080, 6000);
    addTearDown(tester.view.resetPhysicalSize);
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
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<double> weights(WidgetTester tester) => [
    for (final tile in tester.widgetList<MeasurementTile>(
      find.byType(MeasurementTile),
    ))
      tile.measurement.weightKg,
  ];

  Future<void> openMeasurementsTab(WidgetTester tester) async {
    final tab = find.widgetWithText(Tab, 'Ölçümler');
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
  }

  testWidgets('AC-11.6 Ölçümlerim ekranı yalnızca oturumdaki üyenin '
      'ölçümlerini gösterir', (tester) async {
    await pump(tester, 'u1', const MemberMeasurementsScreen());

    expect(find.text('Ölçümlerim'), findsOneWidget);
    // Yeniden eskiye; başka üyenin ölçümü yoktur.
    expect(weights(tester), [82, 84.5]);
    expect(find.text('Kaydeden: Siz'), findsNWidgets(2));
    expect(find.widgetWithText(OutlinedButton, 'Ölçüm ekle'), findsOneWidget);
  });

  testWidgets('AC-11.9 öğrenci detayının Ölçümler sekmesi öğrencinin '
      'ölçümlerini gösterir; antrenörün eklediği ölçüm antrenör adına '
      'kaydedilir ve üyenin ekranında "Antrenörünüz" olarak görünür', (
    tester,
  ) async {
    await pump(tester, 't1', const ClientDetailScreen(memberId: 'u1'));
    await openMeasurementsTab(tester);

    expect(weights(tester), [82, 84.5]);
    expect(find.text('Kaydeden: Üye'), findsNWidgets(2));
    // Antrenör üyenin girdiği ölçümü düzenleyemez.
    expect(find.byTooltip('Düzenle'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Ölçüm ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kilo (kg)'),
      '81,3',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final added = (await firestore.collection('body_measurements').get()).docs
        .firstWhere((doc) => doc.data()['weightKg'] == 81.3)
        .data();
    expect(added['memberId'], 'u1');
    expect(added['recordedBy'], 't1');
    expect(added['recordedByRole'], 'trainer');
    expect(find.text('Kaydeden: Siz'), findsOneWidget);

    // Aynı kayıt üyenin ekranında.
    await pump(tester, 'u1', const MemberMeasurementsScreen());
    expect(weights(tester), hasLength(3));
    expect(find.text('Kaydeden: Antrenörünüz'), findsOneWidget);
    final byTrainer = tester
        .widgetList<MeasurementTile>(find.byType(MeasurementTile))
        .firstWhere((tile) => tile.measurement.recordedBy == 't1');
    expect(byTrainer.canModify, isFalse);
  });

  testWidgets('AC-11.10 öğrenci ilişkisi sonlanınca antrenör üyenin '
      'ölçümlerini göremez; üye kayıtlarını görmeye devam eder', (
    tester,
  ) async {
    await pump(tester, 't1', const ClientDetailScreen(memberId: 'u1'));
    await openMeasurementsTab(tester);
    expect(weights(tester), [82, 84.5]);

    // İlişki sonlanır; açık ekran kendiliğinden kapanır.
    await firestore.collection('trainer_clients').doc('t1_u1').update({
      'status': 'ended',
    });
    await tester.pumpAndSettle();

    expect(find.text('Bu üye artık öğrenciniz değil.'), findsOneWidget);
    expect(find.byType(MeasurementView), findsNothing);
    expect(find.byType(MeasurementTile), findsNothing);

    // Kayıtlar üyede kalır.
    await pump(tester, 'u1', const MemberMeasurementsScreen());
    expect(weights(tester), [82, 84.5]);
  });

  testWidgets('AC-11.10 öğrencisi olmayan üyenin detayında ölçüm gösterilmez', (
    tester,
  ) async {
    await pump(tester, 't1', const ClientDetailScreen(memberId: 'u2'));

    expect(find.text('Bu üye öğrenciniz değil'), findsOneWidget);
    expect(find.byType(MeasurementView), findsNothing);
  });
}
