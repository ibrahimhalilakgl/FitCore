// P-3.1 – Kimlik doğrulama servisi (docs/06, Bölüm 2)
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import 'firebase_providers.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(firebaseAuthProvider)),
);

/// Firebase Authentication'ı sarmalar. Uygulamanın geri kalanı Firebase'in
/// hata kodlarını görmez; her hata [AppFailure] türlerine çevrilir. Şifre
/// yalnızca Firebase'e iletilir; hiçbir yerde saklanmaz ve günlüğe yazılmaz.
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  /// Oturum açıldığında kullanıcıyı, kapandığında null yayar. Firebase
  /// oturumu cihazda saklar; uygulama yeniden açıldığında oturum sürer.
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// E-posta kaydedilmeden ve girişte kullanılmadan önce baştaki ve sondaki
  /// boşluklar atılır, küçük harfe çevrilir.
  // BR-AUTH-02
  static String normalizeEmail(String email) => email.trim().toLowerCase();

  /// Hesabı oluşturur ve ad soyadı hesabın görünen adına yazar. `users`
  /// kaydını bu servis değil UserRepository oluşturur.
  Future<User> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizeEmail(email),
        password: password,
      );
      final user = credential.user!;
      await user.updateDisplayName(fullName.trim());
      return user;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: normalizeEmail(email),
        password: password,
      );
    } catch (error) {
      throw mapFailure(error);
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Şifre sıfırlama e-postası ister. Adresin kayıtlı olup olmadığı belli
  /// edilmez: kayıtsız adres hatası başarı sayılır, böylece ekran her
  /// durumda aynı mesajı gösterir.
  // BR-AUTH-04
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: normalizeEmail(email));
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') return;
      throw mapFailure(error);
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
