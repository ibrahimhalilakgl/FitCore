// P-5.3 – Salon detayı ekranı testi (AC-5.12)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/screens/member/gym_detail_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  Future<void> addGym(String id, String name) {
    return firestore.collection('gyms').doc(id).set({
      'name': name,
      'nameLower': name.toLowerCase(),
      'city': 'Gaziantep',
      'address': 'Örnek Mah. 1. Sok. No: 1',
      'phone': '3421234567',
      'themeColor': '#388E3C',
      'status': 'active',
      'workingHours': {
        'mon': {'open': '07:00', 'close': '23:00', 'closed': false},
        'sun': {'open': '09:00', 'close': '18:00', 'closed': true},
      },
    });
  }

  Future<void> setUser({String? gymId}) {
    return firestore.collection('users').doc('uye1').set({
      'email': 'uye@ornek.com',
      'fullName': 'Üye Bir',
      'fullNameLower': 'üye bir',
      'role': 'member',
      'gymId': ?gymId,
      'isActive': true,
    });
  }

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await addGym('g1', 'Atlas Spor');
    await addGym('g2', 'Güç Spor');
    await firestore.collection('roles').doc('member').set({
      'name': 'Üye',
      'description': 'Üye',
      'permissions': Permissions.member,
      'isSystem': false,
      'sortOrder': 4,
    });
  });

  Future<void> pumpDetail(WidgetTester tester, String gymId) async {
    tester.view.physicalSize = const Size(1080, 3000);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: 'uye1', email: 'uye@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: MaterialApp(home: GymDetailScreen(gymId: gymId)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('AC-5.12 başka salona bağlı üye "Bu salona katıl" düğmesini '
      'görmez', (tester) async {
    await setUser(gymId: 'g1');
    await pumpDetail(tester, 'g2');

    expect(find.text('Güç Spor'), findsWidgets);
    expect(find.text('Bu salona katıl'), findsNothing);
    expect(find.text('Başka bir salona bağlısınız.'), findsOneWidget);
    expect(find.text('Salonunuz'), findsNothing);
  });

  testWidgets('AC-5.12 kendi salonunun detayında "Salonunuz" etiketi görünür', (
    tester,
  ) async {
    await setUser(gymId: 'g2');
    await pumpDetail(tester, 'g2');

    expect(find.text('Salonunuz'), findsOneWidget);
    expect(find.text('Bu salona katıl'), findsNothing);
    expect(find.text('Başka bir salona bağlısınız.'), findsNothing);
  });

  testWidgets('AC-5.12 salonu olmayan üye onaydan sonra salona katılır', (
    tester,
  ) async {
    await setUser();
    await pumpDetail(tester, 'g2');

    expect(find.text('Pazartesi'), findsOneWidget);
    expect(find.text('07:00–23:00'), findsOneWidget);
    expect(find.text('Kapalı'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, 'Bu salona katıl'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Bu salona katıl'),
      ),
    );
    await tester.pumpAndSettle();

    final user = (await firestore.collection('users').doc('uye1').get())
        .data()!;
    expect(user['gymId'], 'g2');
    expect(find.text('Salonunuz'), findsOneWidget);
  });
}
