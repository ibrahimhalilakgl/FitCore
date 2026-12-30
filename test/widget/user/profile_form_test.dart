// P-4.1 – Profil formu ve profil güncelleme testleri (AC-4.1, AC-4.2)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/repositories/user_repository.dart';
import 'package:yenifit/screens/common/profile_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    await firestore.collection('users').doc('uye1').set({
      'email': 'ayse@ornek.com',
      'fullName': 'Ayşe Kaya',
      'fullNameLower': 'ayşe kaya',
      'phone': '5321234567',
      'role': 'member',
      'isActive': true,
    });
  });

  Future<void> pumpProfile(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: 'uye1', email: 'ayse@ornek.com'),
            ),
          ),
          firestoreProvider.overrideWithValue(firestore),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder saveButton() => find.widgetWithText(FilledButton, 'Kaydet');
  Future<Map<String, dynamic>> record() async =>
      (await firestore.collection('users').doc('uye1').get()).data()!;

  testWidgets('AC-4.2 geçersiz telefon ve boy değerinde alan altında hata '
      'görünür ve kayıt değişmez', (tester) async {
    await pumpProfile(tester);
    expect(find.text('ayse@ornek.com'), findsWidgets);
    expect(tester.widget<FilledButton>(saveButton()).onPressed, isNull);

    await tester.enterText(field('Telefon (isteğe bağlı)'), '05321234567');
    await tester.enterText(field('Boy (cm) (isteğe bağlı)'), '90');
    await tester.pump();
    await tester.ensureVisible(saveButton());
    await tester.tap(saveButton());
    await tester.pumpAndSettle();

    expect(
      find.text('Telefon numarasını başında 0 olmadan 10 hane olarak girin.'),
      findsOneWidget,
    );
    expect(find.text('Değer 100 ile 250 arasında olmalıdır.'), findsOneWidget);
    final data = await record();
    expect(data['phone'], '5321234567');
    expect(data.containsKey('heightCm'), isFalse);
  });

  testWidgets('AC-4.1 ad, telefon ve boy değiştirilip kaydedilince kayıt '
      'güncellenir', (tester) async {
    await pumpProfile(tester);

    await tester.enterText(field('Ad soyad'), 'Ayşe Kaya Demir');
    await tester.enterText(field('Telefon (isteğe bağlı)'), '');
    await tester.enterText(field('Boy (cm) (isteğe bağlı)'), '168,5');
    await tester.pump();
    await tester.ensureVisible(saveButton());
    await tester.tap(saveButton());
    await tester.pumpAndSettle();

    final data = await record();
    expect(data['fullName'], 'Ayşe Kaya Demir');
    expect(data['fullNameLower'], 'ayşe kaya demir');
    expect(data.containsKey('phone'), isFalse);
    expect(data['heightCm'], 168.5);
    expect(data['email'], 'ayse@ornek.com');
    expect(data['role'], 'member');
    expect(find.text('Profiliniz güncellendi.'), findsOneWidget);
  });

  test('AC-4.1 antrenörün adı değişince antrenör profilindeki ad da aynı '
      'yazmada güncellenir', () async {
    await firestore.collection('users').doc('ant1').set({
      'email': 'ant@ornek.com',
      'fullName': 'Can Öz',
      'fullNameLower': 'can öz',
      'role': 'trainer',
      'gymId': 'salon1',
      'isActive': true,
    });
    await firestore.collection('trainer_profiles').doc('ant1').set({
      'gymId': 'salon1',
      'userId': 'ant1',
      'fullName': 'Can Öz',
      'fullNameLower': 'can öz',
      'bio': 'Kuvvet antrenörü',
      'isActive': true,
    });
    final repository = UserRepository(firestore);
    final trainer = (await repository.watchUser('ant1').first)!;

    await repository.updateProfile(
      user: trainer,
      fullName: 'Can IŞIK',
      gender: Gender.male,
    );

    final profile =
        (await firestore.collection('trainer_profiles').doc('ant1').get())
            .data()!;
    expect(profile['fullName'], 'Can IŞIK');
    expect(profile['fullNameLower'], 'can ışık');
    expect(profile['bio'], 'Kuvvet antrenörü');
    final user = (await firestore.collection('users').doc('ant1').get())
        .data()!;
    expect(user['fullNameLower'], 'can ışık');
    expect(user['gender'], 'male');
  });

  test(
    'AC-4.2 doğum tarihi bugünden önce olmalı ve yaş 13–100 arasında olmalıdır',
    () {
      final today = DateTime(2026, 12, 30);
      String? check(DateTime? value) =>
          ProfileForm.validateBirthDate(value, today: today);
      const message = 'Geçerli bir doğum tarihi seçin.';

      expect(check(null), isNull);
      expect(check(DateTime(2000, 5, 1)), isNull);
      expect(check(DateTime(2013, 12, 30)), isNull); // bugün 13 yaşında
      expect(check(DateTime(2013, 12, 31)), message); // yarın 13 olacak
      expect(check(DateTime(2027, 1, 1)), message);
      expect(check(DateTime(1920, 1, 1)), message);
    },
  );

  test('AC-4.1 modelde değişiklik: AppUser kopyası güncel alanları taşır', () {
    const user = AppUser(
      id: 'u1',
      email: 'a@b.com',
      fullName: 'Ali Veli',
      fullNameLower: 'ali veli',
      role: UserRole.member,
      isActive: true,
    );

    expect(user.copyWith(phone: '5321234567').phone, '5321234567');
    expect(user.copyWith(fullName: 'Ali Can').fullNameLower, 'ali veli');
  });
}
