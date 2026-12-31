// P-8.3 – Antrenörler ve antrenör detayı ekranları testi (AC-8.12, AC-8.18)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/utils/date_utils.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/core/utils/slot_utils.dart';
import 'package:yenifit/screens/member/trainer_detail_screen.dart';
import 'package:yenifit/screens/member/trainers_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  final today = MembershipUtils.startOfDay(DateTime.now());
  final tomorrow = DateTime(today.year, today.month, today.day + 1);

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  Future<void> seedValidMembership() => seedMembership(
    firestore,
    id: 'm1',
    memberId: 'u1',
    start: today.subtract(const Duration(days: 5)),
    end: MembershipUtils.endOfDay(today.add(const Duration(days: 24))),
  );

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1080, 3600);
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
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapChip(WidgetTester tester, String label) async {
    final chip = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  testWidgets('AC-8.18 antrenörler listelenir, ada göre aranır ve uzmanlığa '
      'göre süzülür', (tester) async {
    await seedTrainerProfile(
      firestore,
      't2',
      'Ayşe Koşar',
      specialties: ['cardio', 'fat_loss'],
      isAcceptingClients: false,
    );
    await seedTrainerProfile(firestore, 't3', 'Eski Antrenör', isActive: false);
    await seedTrainerProfile(firestore, 't4', 'Başka Salon', gymId: 'g2');
    await pump(tester, const MemberTrainersScreen());

    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('Ayşe Koşar'), findsOneWidget);
    expect(find.text('Kardiyo, Yağ yakımı'), findsOneWidget);
    expect(find.text('Yeni öğrenci almıyor'), findsOneWidget);
    expect(find.text('Deniz Antrenör'), findsOneWidget);
    // Antrenörlükten çıkarılan ve başka salonun antrenörü listede yoktur.
    expect(find.text('Eski Antrenör'), findsNothing);
    expect(find.text('Başka Salon'), findsNothing);

    await tapChip(tester, 'Kardiyo');
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Ayşe Koşar'), findsOneWidget);

    await tapChip(tester, 'Rehabilitasyon');
    expect(find.text('Aramanızla eşleşen kayıt bulunamadı.'), findsOneWidget);

    await tapChip(tester, 'Tümü');
    await tester.enterText(find.byType(TextField), 'deniz');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Deniz Antrenör'), findsOneWidget);
  });

  testWidgets('AC-8.18 antrenör yokken boş durum görünür', (tester) async {
    await firestore.collection('trainer_profiles').doc('t1').update({
      'isActive': false,
    });
    await pump(tester, const MemberTrainersScreen());

    expect(find.text('Salonunuzda henüz antrenör yok'), findsOneWidget);
  });

  testWidgets('AC-8.18 antrenör detayında seçilen günün boş saatleri görünür; '
      'dolu saat görünmez', (tester) async {
    await seedValidMembership();
    await firestore.collection('trainer_profiles').doc('t1').update({
      'bio': 'Kuvvet antrenörü',
    });
    await seedAvailability(
      firestore,
      weekday: tomorrow.weekday,
      start: '09:00',
      end: '12:00',
    );
    final taken = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 10);
    final key = SlotUtils.slotKeyFor(taken);
    await firestore.collection('appointment_slots').doc('t1_$key').set({
      'gymId': 'g1',
      'trainerId': 't1',
      'memberId': 'u9',
      'appointmentId': 'r9',
      'slotKey': key,
      'startAt': Timestamp.fromDate(taken),
    });
    await pump(tester, const TrainerDetailScreen(trainerId: 't1'));

    expect(find.text('Deniz Antrenör'), findsWidgets);
    expect(find.text('4 yıl deneyim'), findsOneWidget);
    expect(find.text('Kuvvet antrenörü'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Kuvvet'), findsOneWidget);
    // 14 günlük gün seçici
    expect(find.byType(ChoiceChip), findsNWidgets(14));

    await tapChip(tester, AppDateUtils.dayChip(tomorrow));
    expect(find.widgetWithText(OutlinedButton, '09:00'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '11:00'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '10:00'), findsNothing);
    expect(find.text('Bu gün için boş saat yok.'), findsNothing);

    // Müsaitlik tanımlı olmayan günde boş saat yoktur.
    final dayAfter = DateTime(today.year, today.month, today.day + 2);
    await tapChip(tester, AppDateUtils.dayChip(dayAfter));
    expect(find.text('Bu gün için boş saat yok.'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('AC-8.12 geçerli üyeliği olmayan üye saatler yerine bilgi '
      'bandını görür', (tester) async {
    await seedAvailability(
      firestore,
      weekday: tomorrow.weekday,
      start: '09:00',
      end: '12:00',
    );
    // Durumu active ama bitişi geçmiş üyelik geçerli sayılmaz.
    await seedMembership(
      firestore,
      memberId: 'u1',
      start: today.subtract(const Duration(days: 40)),
      end: MembershipUtils.endOfDay(today.subtract(const Duration(days: 2))),
    );
    await pump(tester, const TrainerDetailScreen(trainerId: 't1'));

    expect(
      find.text('Randevu isteyebilmek için geçerli bir üyeliğiniz olmalı.'),
      findsOneWidget,
    );
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
  });
}
