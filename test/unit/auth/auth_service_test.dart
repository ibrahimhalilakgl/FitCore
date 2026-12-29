// P-3.1 – Kimlik doğrulama servisi testleri (AC-3.11)
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/services/auth_service.dart';

void main() {
  test('AC-3.11 e-posta kırpılır ve küçük harfe çevrilir', () {
    expect(
      AuthService.normalizeEmail('  Uye@YeniFit.COM  '),
      'uye@yenifit.com',
    );
    expect(AuthService.normalizeEmail('uye@yenifit.com'), 'uye@yenifit.com');
  });

  test(
    'AC-3.11 kayıtta hesap düzeltilmiş e-posta ve görünen adla açılır',
    () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth);

      final user = await service.register(
        email: '  Ayse.Kaya@Ornek.COM ',
        password: 'abcd1234',
        fullName: '  Ayşe Kaya ',
      );

      expect(user.email, 'ayse.kaya@ornek.com');
      expect(auth.currentUser?.displayName, 'Ayşe Kaya');
    },
  );

  test(
    'AC-3.11 giriş düzeltilmiş e-postayla yapılır ve oturum akışına yansır',
    () async {
      final auth = MockFirebaseAuth(
        mockUser: MockUser(uid: 'uye1', email: 'uye@yenifit.com'),
      );
      final service = AuthService(auth);
      expect(service.currentUser, isNull);

      await service.signIn(email: ' UYE@yenifit.com ', password: 'abcd1234');
      expect(service.currentUser?.uid, 'uye1');
      expect(await service.authStateChanges().first, isNotNull);

      await service.signOut();
      expect(service.currentUser, isNull);
    },
  );
}
