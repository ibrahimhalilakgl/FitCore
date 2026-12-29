// P-3.5 – Giriş ve kayıt formu testleri (AC-3.1, AC-3.3)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yenifit/screens/auth/forgot_password_screen.dart';
import 'package:yenifit/screens/auth/login_screen.dart';
import 'package:yenifit/screens/auth/register_screen.dart';
import 'package:yenifit/services/firebase_providers.dart';

const _required = 'Bu alan zorunludur.';

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;

  setUp(() {
    auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'uye1', email: 'uye@ornek.com'),
    );
    firestore = FakeFirebaseFirestore();
  });

  Widget app(Widget screen) => ProviderScope(
    overrides: [
      firebaseAuthProvider.overrideWithValue(auth),
      firestoreProvider.overrideWithValue(firestore),
    ],
    child: MaterialApp(home: screen),
  );

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder button(String label) => find.widgetWithText(FilledButton, label);

  testWidgets('AC-3.3 kayıt formu boş gönderilince her alan zorunlu uyarısı '
      'verir ve istek gönderilmez', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));

    await tester.ensureVisible(button('Kayıt ol'));
    await tester.tap(button('Kayıt ol'));
    await tester.pumpAndSettle();

    expect(find.text(_required), findsNWidgets(4));
    expect(auth.currentUser, isNull);
    expect((await firestore.collection('users').get()).docs, isEmpty);
  });

  testWidgets('AC-3.3 kayıt formu hatalı değerlerle her alanın altında kendi '
      'mesajını gösterir ve istek gönderilmez', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));

    await tester.enterText(field('Ad soyad'), 'Al');
    await tester.enterText(field('E-posta'), 'a@b');
    await tester.enterText(field('Şifre'), 'abc12');
    await tester.enterText(field('Şifre tekrar'), 'baska123');
    await tester.ensureVisible(button('Kayıt ol'));
    await tester.tap(button('Kayıt ol'));
    await tester.pumpAndSettle();

    expect(find.text('Ad soyad en az 3 karakter olmalıdır.'), findsOneWidget);
    expect(find.text('Geçerli bir e-posta adresi girin.'), findsOneWidget);
    expect(
      find.text(
        'Şifre en az 8 karakter olmalı, en az bir harf ve bir rakam '
        'içermelidir.',
      ),
      findsOneWidget,
    );
    expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
    expect(auth.currentUser, isNull);
    expect((await firestore.collection('users').get()).docs, isEmpty);
  });

  testWidgets('AC-3.1 geçerli bilgilerle kayıt olunca users kaydı üye, '
      'salonsuz ve etkin olarak oluşur', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));

    await tester.enterText(field('Ad soyad'), 'Ayşe Kaya');
    await tester.enterText(field('E-posta'), '  Ayse@Ornek.com ');
    await tester.enterText(field('Şifre'), 'abcd1234');
    await tester.enterText(field('Şifre tekrar'), 'abcd1234');
    await tester.ensureVisible(button('Kayıt ol'));
    await tester.tap(button('Kayıt ol'));
    await tester.pumpAndSettle();

    final account = auth.currentUser;
    expect(account, isNotNull);
    final record = await firestore.collection('users').doc(account!.uid).get();
    expect(record.exists, isTrue);
    expect(record.data()!['role'], 'member');
    expect(record.data()!.containsKey('gymId'), isFalse);
    expect(record.data()!['isActive'], isTrue);
    expect(record.data()!['fullName'], 'Ayşe Kaya');
    expect(record.data()!['email'], 'ayse@ornek.com');
    expect(find.text(_required), findsNothing);
  });

  testWidgets('AC-3.3 giriş formu boş ve hatalı e-postayla mesaj gösterir, '
      'istek göndermez', (tester) async {
    await tester.pumpWidget(app(const LoginScreen()));

    await tester.tap(button('Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text(_required), findsNWidgets(2));
    expect(auth.currentUser, isNull);

    await tester.enterText(field('E-posta'), 'gecersiz');
    await tester.enterText(field('Şifre'), 'abcd1234');
    await tester.pumpAndSettle();
    expect(find.text('Geçerli bir e-posta adresi girin.'), findsOneWidget);
    expect(find.text(_required), findsNothing);
    await tester.tap(button('Giriş yap'));
    await tester.pumpAndSettle();
    expect(auth.currentUser, isNull);
  });

  testWidgets('AC-3.3 giriş formu geçerli bilgilerle oturum açar; şifre '
      'göster/gizle düğmesi çalışır', (tester) async {
    await tester.pumpWidget(app(const LoginScreen()));

    await tester.enterText(field('E-posta'), 'uye@ornek.com');
    await tester.enterText(field('Şifre'), 'abcd1234');
    expect(find.byTooltip('Şifreyi göster'), findsOneWidget);
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();
    expect(find.byTooltip('Şifreyi gizle'), findsOneWidget);

    await tester.tap(button('Giriş yap'));
    await tester.pumpAndSettle();
    expect(auth.currentUser?.uid, 'uye1');
  });

  testWidgets('AC-3.3 şifre sıfırlama gönderimden sonra form yerine bilgi '
      'metnini gösterir', (tester) async {
    await tester.pumpWidget(app(const ForgotPasswordScreen()));

    await tester.tap(button('Sıfırlama bağlantısı gönder'));
    await tester.pumpAndSettle();
    expect(find.text(_required), findsOneWidget);

    await tester.enterText(field('E-posta'), 'kayitsiz@ornek.com');
    await tester.tap(button('Sıfırlama bağlantısı gönder'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'E-posta adresiniz kayıtlıysa sıfırlama bağlantısı gönderildi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Girişe dön'), findsOneWidget);
    expect(field('E-posta'), findsNothing);
  });
}
