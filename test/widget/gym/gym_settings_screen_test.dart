// P-5.4 – Salon ayarları ekranı ve salon teması testleri (AC-5.9, AC-5.10)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yenifit/app.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/theme/app_theme.dart';
import 'package:yenifit/models/gym.dart';
import 'package:yenifit/screens/gym/gym_settings_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';
import 'package:yenifit/services/preferences_provider.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    SharedPreferences.setMockInitialValues({'themeMode': 'light'});
    await firestore.collection('gyms').doc('g1').set({
      'name': 'Güç Spor',
      'nameLower': 'güç spor',
      'ownerId': 'sahip1',
      'applicationId': 'sahip1',
      'city': 'Gaziantep',
      'address': 'Örnek Mah. 1. Sok. No: 1',
      'phone': '3421234567',
      'themeColor': '#F4511E',
      'currentOccupancy': 0,
      'status': 'active',
      'workingHours': DayHours.defaultWeek(
        open: '07:00',
        close: '23:00',
      ).map((key, value) => MapEntry(key, value.toMap())),
      'settings': GymSettings.defaults().toMap(),
    });
    await firestore.collection('roles').doc('gym_owner').set({
      'name': 'Salon Yöneticisi',
      'description': 'Salon',
      'permissions': Permissions.gym,
      'isSystem': false,
      'sortOrder': 2,
    });
    await firestore.collection('users').doc('sahip1').set({
      'email': 'sahip@ornek.com',
      'fullName': 'Salon Sahibi',
      'fullNameLower': 'salon sahibi',
      'role': 'gym_owner',
      'gymId': 'g1',
      'isActive': true,
    });
  });

  MockFirebaseAuth auth() => MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(uid: 'sahip1', email: 'sahip@ornek.com'),
  );
  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Future<Map<String, dynamic>> gym() async =>
      (await firestore.collection('gyms').doc('g1').get()).data()!;

  Future<void> pumpSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 5200);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(auth()),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: GymSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('AC-5.9 kural alanları sınır dışı değerle kaydedilemez', (
    tester,
  ) async {
    await pumpSettings(tester);

    await tester.enterText(field('Kapasite (kişi)'), '0');
    await tester.enterText(field('Dondurma hakkı (gün)'), '181');
    await tester.enterText(field('Randevu iptal süresi (saat)'), '12,5');
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Değer 1 ile 5000 arasında olmalıdır.'), findsOneWidget);
    expect(find.text('Değer 0 ile 180 arasında olmalıdır.'), findsOneWidget);
    expect(find.text('Değer 0 ile 72 arasında olmalıdır.'), findsOneWidget);
    final settings = (await gym())['settings'] as Map;
    expect(settings['capacity'], 100);
    expect(settings['freezeMaxDays'], 30);
  });

  testWidgets('AC-5.9 geçerli değerler ve seçilen renk birlikte kaydedilir; '
      'renk bu ekranda anında önizlenir', (tester) async {
    await pumpSettings(tester);
    final before = Theme.of(tester.element(find.text('Kurallar')))
        .colorScheme
        .primary;

    await tester.tap(find.byTooltip('Mavi'));
    await tester.pumpAndSettle();
    final preview = Theme.of(tester.element(find.text('Kurallar')))
        .colorScheme
        .primary;
    expect(preview, isNot(before));
    expect(
      preview,
      AppTheme.light(const Color(0xFF1976D2)).colorScheme.primary,
    );
    // Kaydedilmeden kayıt değişmez.
    expect((await gym())['themeColor'], '#F4511E');

    await tester.enterText(field('Kapasite (kişi)'), '250');
    await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await tester.pumpAndSettle();

    final data = await gym();
    expect(data['themeColor'], '#1976D2');
    expect((data['settings'] as Map)['capacity'], 250);
    expect(data['ownerId'], 'sahip1');
    expect(find.text('Salon ayarları kaydedildi.'), findsOneWidget);
  });

  testWidgets('AC-5.10 salonun tema rengi değişince uygulama yeniden giriş '
      'gerekmeden yeni renge döner', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          firebaseAuthProvider.overrideWithValue(auth()),
          firestoreProvider.overrideWithValue(firestore),
          sharedPreferencesProvider.overrideWithValue(preferences),
        ],
        child: const YeniFitApp(),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await settle();
    Color primary() =>
        Theme.of(tester.element(find.text('Ana Sayfa').first))
            .colorScheme
            .primary;
    expect(
      primary(),
      AppTheme.light(const Color(0xFFF4511E)).colorScheme.primary,
    );

    await firestore.collection('gyms').doc('g1').update({
      'themeColor': '#388E3C',
    });
    await settle();

    expect(
      primary(),
      AppTheme.light(const Color(0xFF388E3C)).colorScheme.primary,
    );
  });
}
