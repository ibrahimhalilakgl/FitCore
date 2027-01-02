// P-3.6, P-14.3 – Uygulamanın oturum davranışı: pasif hesap, ilk kurulum, ayarlar
// (AC-3.8, AC-3.12, AC-3.14, AC-3.16, AC-3.18)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yenifit/app.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/models/role.dart';
import 'package:yenifit/providers/user/user_providers.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/services/preferences_provider.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> addUser(
    String uid,
    String role, {
    String? gymId,
    bool isActive = true,
  }) {
    return firestore.collection('users').doc(uid).set({
      'email': '$uid@ornek.com',
      'fullName': 'Deneme $uid',
      'fullNameLower': 'deneme $uid',
      'role': role,
      'gymId': ?gymId,
      'isActive': isActive,
    });
  }

  Future<void> addRole(String code, List<String> permissions) {
    return firestore.collection('roles').doc(code).set({
      'name': code,
      'description': code,
      'permissions': permissions,
      'isSystem': code == 'super_admin',
      'sortOrder': 1,
    });
  }

  Future<void> addGym(String id) {
    return firestore.collection('gyms').doc(id).set({
      'name': 'Güç Spor',
      'themeColor': '#F4511E',
      'status': 'active',
    });
  }

  MockFirebaseAuth signedInAs(String uid) => MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(uid: uid, email: '$uid@ornek.com'),
  );

  Future<void> pumpApp(WidgetTester tester, MockFirebaseAuth auth) async {
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          firebaseAuthProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(firestore),
          sharedPreferencesProvider.overrideWithValue(preferences),
        ],
        child: const YeniFitApp(),
      ),
    );
    await settle(tester);
  }

  testWidgets('AC-3.8 oturum yokken giriş ekranı açılır', (tester) async {
    await pumpApp(tester, MockFirebaseAuth());

    expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);
    expect(find.text('Hesabınız yok mu? Kayıt olun'), findsOneWidget);
  });

  testWidgets('AC-3.8 pasif hesabın oturumu kapatılır ve giriş ekranında '
      'neden gösterilir', (tester) async {
    await addUser('uye1', 'member', isActive: false);
    await addRole('member', Permissions.member);
    final auth = signedInAs('uye1');

    await pumpApp(tester, auth);

    expect(auth.currentUser, isNull);
    expect(
      find.text(
        'Hesabınız devre dışı bırakılmış. Lütfen yönetimle iletişime geçin.',
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);
  });

  testWidgets('AC-3.8 oturumu açıkken pasifleştirilen kullanıcı da girişe '
      'döndürülür', (tester) async {
    await addUser('uye1', 'member');
    await addRole('member', Permissions.member);
    final auth = signedInAs('uye1');
    await pumpApp(tester, auth);
    expect(find.text('Ana Sayfa'), findsOneWidget);

    await firestore.collection('users').doc('uye1').update({'isActive': false});
    await settle(tester);

    expect(auth.currentUser, isNull);
    expect(
      find.text(
        'Hesabınız devre dışı bırakılmış. Lütfen yönetimle iletişime geçin.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('AC-3.14 rol kaydı yokken platform yöneticisi rolleri yükler ve '
      'uygulama açılır', (tester) async {
    await addUser('admin1', 'super_admin');

    await pumpApp(tester, signedInAs('admin1'));
    expect(find.text('İlk kurulum'), findsOneWidget);

    await tester.tap(find.text('Varsayılan rolleri yükle'));
    await settle(tester);

    final roles = await firestore.collection('roles').get();
    expect(roles.docs.map((doc) => doc.id).toSet(), {
      'super_admin',
      'gym_owner',
      'trainer',
      'member',
    });
    expect(find.text('İlk kurulum'), findsNothing);
    for (final tab in [
      'Ana Sayfa',
      'Başvurular',
      'Salonlar',
      'Kullanıcılar',
      'Menü',
    ]) {
      expect(find.text(tab), findsWidgets, reason: tab);
    }
  });

  testWidgets('AC-3.14 rol kaydı yokken diğer kullanıcılar kurulum mesajını '
      'görür; roller yüklenince uygulama kendiliğinden açılır', (tester) async {
    await addUser('uye1', 'member');
    final auth = signedInAs('uye1');

    await pumpApp(tester, auth);

    expect(find.text('Sistem kurulumu henüz tamamlanmadı.'), findsOneWidget);
    expect(find.text('Varsayılan rolleri yükle'), findsNothing);
    expect(find.text('Çıkış yap'), findsOneWidget);

    await addRole('member', Permissions.member);
    await settle(tester);
    expect(find.text('Sistem kurulumu henüz tamamlanmadı.'), findsNothing);
    expect(find.text('Menü'), findsOneWidget);
  });

  // P-14.3
  testWidgets('AC-3.18 rol kaydı okunamadığında kurulum ekranı gösterilmez', (
    tester,
  ) async {
    await addUser('uye1', 'member');
    await addRole('member', Permissions.member);
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          firebaseAuthProvider.overrideWithValue(signedInAs('uye1')),
          firestoreProvider.overrideWithValue(firestore),
          sharedPreferencesProvider.overrideWithValue(preferences),
          // Kayıt anındaki durum: önce "kayıt yok" bilgisi gelir, ardından rol
          // kaydının okunması reddedilir.
          currentRoleProvider.overrideWith(
            (ref) => Stream<Role?>.multi((controller) {
              controller
                ..add(null)
                ..addError(
                  const PermissionFailure('Bu işlem için yetkiniz yok.'),
                );
            }),
          ),
        ],
        child: const YeniFitApp(),
      ),
    );
    await settle(tester);

    // Okuma hatası "rol yok" sayılmaz: kurulum mesajı gösterilmez.
    expect(find.text('Sistem kurulumu henüz tamamlanmadı.'), findsNothing);
    expect(find.text('İlk kurulum'), findsNothing);
  });

  testWidgets('AC-3.12 salonu olan üye beş sekmeyi, salonu olmayan üye iki '
      'sekmeyi görür', (tester) async {
    await addRole('member', Permissions.member);
    await addGym('salon1');
    await addUser('uye1', 'member', gymId: 'salon1');

    await pumpApp(tester, signedInAs('uye1'));
    for (final tab in [
      'Ana Sayfa',
      'Program',
      'QR Kodum',
      'Randevular',
      'Menü',
    ]) {
      expect(find.widgetWithText(NavigationDestination, tab), findsOneWidget);
    }

    // Üye salondan ayrılır: sekmeler yeniden giriş gerekmeden azalır.
    await firestore.collection('users').doc('uye1').update({'gymId': null});
    await settle(tester);
    expect(find.byType(NavigationDestination), findsNWidgets(2));
    expect(find.widgetWithText(NavigationDestination, 'Program'), findsNothing);
  });

  testWidgets('AC-3.16 Ayarlar: tema seçimi anında uygulanır; çıkış onay ister '
      've giriş ekranına döner', (tester) async {
    await addRole('member', Permissions.member);
    await addUser('uye1', 'member');
    final auth = signedInAs('uye1');
    await pumpApp(tester, auth);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Menü'));
    await settle(tester);
    await tester.tap(find.text('Ayarlar'));
    await settle(tester);
    expect(find.text('Görünüm'), findsOneWidget);
    expect(find.text('Sürüm 1.0.0'), findsOneWidget);

    await tester.tap(find.text('Koyu'));
    await settle(tester);
    expect(
      Theme.of(tester.element(find.text('Görünüm'))).brightness,
      Brightness.dark,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('themeMode'), 'dark');

    // Çıkış: önce onay penceresi; "Vazgeç" oturumu kapatmaz.
    await tester.tap(find.text('Çıkış yap'));
    await settle(tester);
    expect(find.text('Vazgeç'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await settle(tester);
    expect(auth.currentUser, isNotNull);

    await tester.tap(find.text('Çıkış yap'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Çıkış yap'));
    await settle(tester);
    expect(auth.currentUser, isNull);
    expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);
    expect(find.text('Görünüm'), findsNothing);
  });
}

/// Akışların ve yönlendirmenin yerleşmesi için birkaç kare ilerletir. Açılış
/// ekranındaki sonsuz animasyon yüzünden `pumpAndSettle` kullanılmaz.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}
