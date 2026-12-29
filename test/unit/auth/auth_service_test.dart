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

  test('AC-3.11 giriş ve çıkış oturum akışına yansır', () async {
    final auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'uye1', email: 'uye@yenifit.com'),
    );
    final service = AuthService(auth);
    expect(service.currentUser, isNull);
    // Akış, oturum açılmadan önce dinlenmeye başlanır; uygulama da böyle yapar.
    final states = <String?>[];
    final subscription = service.authStateChanges().listen(
      (user) => states.add(user?.uid),
    );

    await service.signIn(email: ' UYE@yenifit.com ', password: 'abcd1234');
    await Future<void>.delayed(Duration.zero);
    expect(service.currentUser?.uid, 'uye1');
    expect(states.last, 'uye1');

    await service.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(service.currentUser, isNull);
    expect(states.last, isNull);
    await subscription.cancel();
  });
}
