// P-12.2 – Bildirimler ekranı ve zil rozeti testi (AC-12.5 – AC-12.7)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/common/notifications_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/notification_bell.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addNotification(
    String id, {
    String userId = 'u1',
    bool isRead = false,
    DateTime? createdAt,
    String title = 'Üyeliğiniz başladı',
    String body = 'Aylık üyeliğiniz 9 Şubat 2027 tarihine kadar geçerli.',
    String type = 'membership_granted',
  }) {
    return firestore.collection('notifications').doc(id).set({
      'userId': userId,
      'gymId': 'g1',
      'type': type,
      'title': title,
      'body': body,
      'isRead': isRead,
      'createdBy': 'sahip1',
      'createdAt': Timestamp.fromDate(
        createdAt ?? DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  /// Üst çubuğunda zil olan bir ana sayfa ve gerçek rotasıyla S06.
  Future<void> pumpApp(
    WidgetTester tester, {
    bool openScreen = true,
    double height = 4800,
  }) async {
    tester.view.physicalSize = Size(1080, height);
    addTearDown(tester.view.resetPhysicalSize);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            appBar: AppBar(
              title: const Text('Ana Sayfa'),
              actions: const [NotificationBell()],
            ),
          ),
          routes: [
            GoRoute(
              path: 'notifications',
              builder: (_, _) => const NotificationsScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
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
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    if (openScreen) {
      await tester.tap(find.byType(NotificationBell));
      await tester.pumpAndSettle();
    }
  }

  /// Rozette yazan sayı; rozet görünmüyorsa null.
  String? badge(WidgetTester tester) {
    final widget = tester.widget<Badge>(
      find.descendant(
        of: find.byType(NotificationBell),
        matching: find.byType(Badge),
      ),
    );
    return widget.isLabelVisible ? (widget.label! as Text).data : null;
  }

  Future<bool> isRead(String id) async =>
      (await firestore.collection('notifications').doc(id).get())
              .data()!['isRead']
          as bool;

  testWidgets('AC-12.5 bildirim yokken boş durum görünür ve rozet yoktur; '
      'yeni bildirim gelince rozet bir artar ve bildirim okunmamış görünür', (
    tester,
  ) async {
    await pumpApp(tester, openScreen: false);
    expect(badge(tester), isNull);

    // Başkasına giden bildirim rozeti değiştirmez.
    await addNotification('baskasi', userId: 't1');
    await tester.pumpAndSettle();
    expect(badge(tester), isNull);

    await addNotification('n1');
    await tester.pumpAndSettle();
    expect(badge(tester), '1');
    await addNotification('n2', title: 'Randevunuz onaylandı');
    await tester.pumpAndSettle();
    expect(badge(tester), '2');

    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    expect(find.text('Bildirimler'), findsOneWidget);
    expect(find.byType(NotificationTile), findsNWidgets(2));
    expect(find.byKey(const ValueKey('unread-dot')), findsNWidgets(2));
    expect(find.text('5 dk önce'), findsNWidgets(2));
    final title = tester.widget<Text>(find.text('Üyeliğiniz başladı'));
    expect(title.style!.fontWeight, FontWeight.bold);
  });

  testWidgets('AC-12.5 bildirim yokken "Bildiriminiz yok" görünür', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('Bildiriminiz yok'), findsOneWidget);
    final markAll = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Tümünü okundu yap'),
    );
    expect(markAll.onPressed, isNull);
  });

  testWidgets('AC-12.6 bildirime dokununca okundu olur ve rozet azalır; '
      '"Tümünü okundu yap" rozeti kaldırır', (tester) async {
    await addNotification('n1', title: 'Birinci');
    await addNotification(
      'n2',
      title: 'İkinci',
      createdAt: DateTime.now().subtract(const Duration(hours: 30)),
    );
    await addNotification(
      'n3',
      title: 'Üçüncü',
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    );
    await pumpApp(tester, openScreen: false);
    expect(badge(tester), '3');
    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    // Yeniden eskiye sıralıdır.
    final titles = [
      for (final tile in tester.widgetList<NotificationTile>(
        find.byType(NotificationTile),
      ))
        tile.notification.title,
    ];
    expect(titles, ['Birinci', 'İkinci', 'Üçüncü']);

    await tester.tap(find.text('Birinci'));
    await tester.pumpAndSettle();

    expect(await isRead('n1'), isTrue);
    expect(await isRead('n2'), isFalse);
    expect(find.byKey(const ValueKey('unread-dot')), findsNWidgets(2));
    expect(
      tester.widget<Text>(find.text('Birinci')).style!.fontWeight,
      FontWeight.normal,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Tümünü okundu yap'));
    await tester.pumpAndSettle();

    expect(await isRead('n2'), isTrue);
    expect(await isRead('n3'), isTrue);
    expect(find.byKey(const ValueKey('unread-dot')), findsNothing);

    // Ana sayfaya dönünce rozet yoktur.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(badge(tester), isNull);
  });

  testWidgets('AC-12.7 bildirim yana kaydırılarak silinir', (tester) async {
    await addNotification('n1', title: 'Birinci');
    await addNotification(
      'n2',
      title: 'İkinci',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    );
    await pumpApp(tester);

    await tester.drag(find.text('Birinci'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Birinci'), findsNothing);
    expect(find.text('İkinci'), findsOneWidget);
    final remaining = await firestore.collection('notifications').get();
    expect(remaining.docs.map((doc) => doc.id).toList(), ['n2']);

    // Son bildirim de silinince boş durum görünür.
    await tester.drag(find.text('İkinci'), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Bildiriminiz yok'), findsOneWidget);
    expect((await firestore.collection('notifications').get()).docs, isEmpty);
  });

  testWidgets('AC-12.5 bildirimler 20\'şer gelir; "Daha fazla göster" devamını '
      'getirir', (tester) async {
    for (var index = 0; index < 23; index++) {
      await addNotification(
        'n$index',
        title: 'Bildirim $index',
        isRead: true,
        createdAt: DateTime(2027, 1, 1).subtract(Duration(hours: index)),
      );
    }
    // Liste yalnızca ekrana sığan satırları çizer; 23 satırın hepsi sığsın
    // diye ekran yüksek tutulur.
    await pumpApp(tester, height: 12000);

    expect(find.byType(NotificationTile), findsNWidgets(20));
    final more = find.widgetWithText(OutlinedButton, 'Daha fazla göster');
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();

    expect(find.byType(NotificationTile), findsNWidgets(23));
    expect(find.text('Daha fazla göster'), findsNothing);
  });

  test('AC-12.5 rozet 99\'dan büyük sayıyı "99+" olarak yazar', () {
    expect(NotificationBell.badgeText(1), '1');
    expect(NotificationBell.badgeText(99), '99');
    expect(NotificationBell.badgeText(100), '99+');
  });
}
