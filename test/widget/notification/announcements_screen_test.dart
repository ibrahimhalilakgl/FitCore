// P-12.3 – Duyurular ekranı testi (AC-12.3, AC-12.8)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/common/announcements_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/widgets/status_chip.dart';

import '../../unit/appointment/appointment_test_data.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> seed(
    String id, {
    String gymId = 'g1',
    String audience = 'all',
    bool isPinned = false,
    DateTime? publishedAt,
    String? title,
    String body = 'Salon bayramın ilk günü kapalıdır.',
  }) {
    return firestore.collection('announcements').doc(id).set({
      'gymId': gymId,
      'title': title ?? 'Duyuru $id',
      'body': body,
      'audience': audience,
      'isPinned': isPinned,
      'publishedAt': Timestamp.fromDate(publishedAt ?? DateTime(2027, 1, 10)),
      'createdBy': 'sahip1',
      'createdByName': gymId == 'global' ? 'YeniFit' : 'Salon Sahibi',
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await seedTrainerGym(firestore);
  });

  Future<void> pumpScreen(WidgetTester tester, String uid) async {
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
        child: const MaterialApp(home: AnnouncementsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> titles(WidgetTester tester) => [
    for (final tile in tester.widgetList<AnnouncementTile>(
      find.byType(AnnouncementTile),
    ))
      tile.announcement.title,
  ];

  Future<Map<String, dynamic>> dataOf(String id) async =>
      (await firestore.collection('announcements').doc(id).get()).data()!;

  Future<void> fillForm(
    WidgetTester tester, {
    String? title,
    String? body,
    String? audience,
  }) async {
    if (title != null) {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Başlık'),
        title,
      );
    }
    if (body != null) {
      await tester.enterText(find.widgetWithText(TextFormField, 'Metin'), body);
    }
    if (audience != null) {
      await tester.tap(find.text('Hedef kitle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(audience).last);
      await tester.pumpAndSettle();
    }
  }

  final save = find.widgetWithText(FilledButton, 'Kaydet');

  testWidgets('AC-12.8 yalnızca üyelere yönelik sabitlenmiş duyuruyu üye en '
      'üstte görür, antrenör görmez', (tester) async {
    await seed(
      'genel',
      title: 'Genel duyuru',
      publishedAt: DateTime(2027, 1, 20),
    );
    await seed(
      'uyeler',
      title: 'Üyelere özel',
      audience: 'members',
      isPinned: true,
      publishedAt: DateTime(2027, 1, 5),
    );
    await seed(
      'antrenorler',
      title: 'Antrenör toplantısı',
      audience: 'trainers',
    );
    await seed('sistem', gymId: 'global', title: 'Bakım çalışması');
    await seed('baskaSalon', gymId: 'g2', title: 'Başka salon');

    await pumpScreen(tester, 'u1');
    expect(titles(tester), ['Üyelere özel', 'Genel duyuru', 'Bakım çalışması']);
    // Sabitlenen duyuruda iğne simgesi vardır; ekran okuyucuya "Sabitlenmiş"
    // olarak okunur.
    final pin = tester.widget<Icon>(find.byIcon(Icons.push_pin));
    expect(pin.semanticLabel, 'Sabitlenmiş');
    // Sistem duyurusunda "Sistem" etiketi vardır.
    expect(find.widgetWithText(StatusChip, 'Sistem'), findsOneWidget);
    expect(find.text('10 Ocak 2027 • YeniFit'), findsOneWidget);
    // Üye duyuru yazamaz.
    expect(find.text('Duyuru ekle'), findsNothing);
    expect(find.byTooltip('İşlemler'), findsNothing);

    await pumpScreen(tester, 't1');
    expect(titles(tester), [
      'Genel duyuru',
      'Antrenör toplantısı',
      'Bakım çalışması',
    ]);
    expect(find.text('Üyelere özel'), findsNothing);
  });

  testWidgets('AC-12.8 duyuru yokken "Henüz duyuru yok" görünür; satıra '
      'dokununca duyurunun tamamı açılır', (tester) async {
    await pumpScreen(tester, 'u1');
    expect(find.text('Henüz duyuru yok'), findsOneWidget);

    final long = List.filled(12, 'Salon bayram boyunca kapalıdır.').join(' ');
    await seed('uzun', title: 'Bayram tatili', body: long);
    await tester.pumpAndSettle();

    final preview = tester.widget<Text>(find.text(long));
    expect(preview.maxLines, 2);
    await tester.tap(find.text('Bayram tatili'));
    await tester.pumpAndSettle();

    final detail = find.byType(AnnouncementDetailSheet);
    expect(detail, findsOneWidget);
    final full = tester.widget<Text>(
      find.descendant(of: detail, matching: find.text(long)),
    );
    expect(full.maxLines, isNull);
    // Hedef kitle yalnızca duyuruyu yönetebilene gösterilir.
    expect(find.textContaining('Hedef kitle'), findsNothing);
  });

  testWidgets('AC-12.8 salon yöneticisi duyuru yayınlar, düzenler ve siler; '
      'form eksik ya da kısa alanla gönderilemez', (tester) async {
    await seed('sistem', gymId: 'global', title: 'Bakım çalışması');
    await pumpScreen(tester, 'sahip1');
    // Sistem duyurusunu salon yöneticisi yönetemez.
    expect(find.byTooltip('İşlemler'), findsNothing);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Duyuru ekle'));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Bu alan zorunludur.'), findsNWidgets(3));

    await fillForm(tester, title: 'ab', body: 'kısa');
    await tester.pumpAndSettle();
    expect(
      find.text('Başlık 3 ile 80 karakter arasında olmalıdır.'),
      findsOneWidget,
    );
    expect(
      find.text('Metin 10 ile 1000 karakter arasında olmalıdır.'),
      findsOneWidget,
    );

    await fillForm(
      tester,
      title: 'Bayram tatili',
      body: 'Salon bayramın ilk günü kapalıdır.',
      audience: 'Üyeler',
    );
    await tester.tap(find.text('Sabitle'));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Duyuru yayınlandı.'), findsOneWidget);
    expect(titles(tester), ['Bayram tatili', 'Bakım çalışması']);
    final created = (await firestore.collection('announcements').get()).docs
        .firstWhere((doc) => doc.id != 'sistem');
    expect(created.data()['gymId'], 'g1');
    expect(created.data()['audience'], 'members');
    expect(created.data()['isPinned'], isTrue);
    expect(created.data()['createdByName'], 'Salon Sahibi');
    expect((await firestore.collection('notifications').get()).docs, isEmpty);

    // Yönetici açılan duyuruda hedef kitleyi görür.
    await tester.tap(find.text('Bayram tatili'));
    await tester.pumpAndSettle();
    expect(find.text('Hedef kitle: Üyeler'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Düzenleme
    await tester.tap(find.byTooltip('İşlemler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();
    expect(find.text('Duyuruyu düzenle'), findsOneWidget);
    await fillForm(tester, title: 'Bayram tatili (güncel)', audience: 'Herkes');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Duyuru güncellendi.'), findsOneWidget);
    final updated = await dataOf(created.id);
    expect(updated['title'], 'Bayram tatili (güncel)');
    expect(updated['audience'], 'all');
    expect(updated['isPinned'], isTrue);
    expect(updated['publishedAt'], created.data()['publishedAt']);

    // Silme
    await tester.tap(find.byTooltip('İşlemler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(
      find.text('Bayram tatili (güncel) duyurusu kalıcı olarak silinecek.'),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Sil'),
      ),
    );
    await tester.pumpAndSettle();
    expect(titles(tester), ['Bakım çalışması']);
    expect(
      (await firestore.collection('announcements').get()).docs,
      hasLength(1),
    );
  });

  testWidgets('AC-12.3 dördüncü duyuru sabitlenmek istenince uyarı görünür; '
      'sabit duyuru düzenlenirken sabit kalabilir', (tester) async {
    for (final id in ['a', 'b', 'c']) {
      await seed(id, isPinned: true, title: 'Sabit $id');
    }
    await pumpScreen(tester, 'sahip1');

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Duyuru ekle'));
    await tester.pumpAndSettle();
    await fillForm(
      tester,
      title: 'Dördüncü',
      body: 'Dördüncü duyurunun metni.',
      audience: 'Herkes',
    );
    await tester.tap(find.text('Sabitle'));
    await tester.pumpAndSettle();

    expect(find.text('En fazla 3 duyuru sabitleyebilirsiniz.'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    // Sabitlenmeden yayınlanır.
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(titles(tester), hasLength(4));
    final pinned = await firestore
        .collection('announcements')
        .where('isPinned', isEqualTo: true)
        .get();
    expect(pinned.docs, hasLength(3));

    // Zaten sabit olan duyuru düzenlenirken anahtar açık kalır ve kaydedilir.
    await tester.tap(find.byTooltip('İşlemler').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Duyuru güncellendi.'), findsOneWidget);
  });
}
