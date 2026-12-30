// P-4.3 – Roller ve yetkiler ekranı testi (AC-4.9)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/repositories/role_repository.dart';
import 'package:yenifit/screens/admin/roles_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await RoleRepository(firestore).seedDefaultRoles();
    await firestore.collection('users').doc('admin1').set({
      'email': 'admin1@ornek.com',
      'fullName': 'Ana Yönetici',
      'fullNameLower': 'ana yönetici',
      'role': 'super_admin',
      'isActive': true,
    });
  });

  Future<void> pumpRole(WidgetTester tester, String roleCode) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: 'admin1', email: 'admin1@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: MaterialApp(home: RolePermissionsScreen(roleCode: roleCode)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('AC-4.9 Platform Yöneticisi rolünde anahtarlar kilitlidir', (
    tester,
  ) async {
    await pumpRole(tester, 'super_admin');

    expect(
      find.textContaining('bu rolün yetkileri düzenlenemez'),
      findsOneWidget,
    );
    final switches = tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(switches, isNotEmpty);
    for (final tile in switches) {
      expect(tile.onChanged, isNull);
      expect(tile.value, isTrue);
    }
    expect(find.widgetWithText(FilledButton, 'Kaydet'), findsNothing);
    expect(find.text('Varsayılana dön'), findsNothing);
  });

  testWidgets('AC-4.9 diğer rollerde platform yetkileri listelenmez; '
      'değişiklik onayla kaydedilir', (tester) async {
    await pumpRole(tester, 'trainer');

    expect(find.text('Platform yetkileri'), findsNothing);
    expect(find.text(Permissions.roleManage), findsNothing);
    expect(find.text('Salon yetkileri'), findsOneWidget);
    final save = find.widgetWithText(FilledButton, 'Kaydet');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    final target = find.widgetWithText(
      SwitchListTile,
      Permissions.catalogManageGym,
    );
    // Liste yalnızca ekrandaki satırları kurar; hedef satıra kaydırılır.
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(target);
    await tester.pumpAndSettle();
    // Kaydedilmeden kayıt değişmez.
    var record = (await firestore.collection('roles').doc('trainer').get())
        .data()!;
    expect(record['permissions'], contains(Permissions.catalogManageGym));
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Bu değişiklik Antrenör rolündeki tüm kullanıcıları anında etkiler.',
      ),
      findsOneWidget,
    );
    // Onay penceresindeki düğme (ekrandaki "Kaydet" ile karışmaması için).
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Kaydet'),
      ),
    );
    await tester.pumpAndSettle();

    record = (await firestore.collection('roles').doc('trainer').get()).data()!;
    expect(
      record['permissions'],
      isNot(contains(Permissions.catalogManageGym)),
    );
    expect((await firestore.collection('audit_logs').get()).docs, hasLength(1));
  });

  testWidgets(
    'AC-4.9 rol kartları ad, yetki sayısı ve kullanıcı sayısını gösterir',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthProvider.overrideWithValue(
              MockFirebaseAuth(
                signedIn: true,
                mockUser: MockUser(uid: 'admin1', email: 'admin1@ornek.com'),
              ),
            ),
            firestoreProvider.overrideWithValue(firestore),
          ],
          child: const MaterialApp(home: RolesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      for (final name in [
        'Platform Yöneticisi',
        'Salon Yöneticisi',
        'Antrenör',
        'Üye',
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text('37 yetki • 1 kullanıcı'), findsOneWidget);
      expect(find.text('11 yetki • 0 kullanıcı'), findsOneWidget);
    },
  );
}
