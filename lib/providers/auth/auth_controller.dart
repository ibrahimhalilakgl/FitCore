// P-3.5 – Giriş, kayıt, çıkış ve şifre sıfırlama işlemlerinin denetleyicisi
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure_mapper.dart';
import '../../repositories/user_repository.dart';
import '../../services/auth_service.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);

/// Ekranlar işlemleri bu denetleyici üzerinden başlatır. Durumu
/// `AsyncValue<void>`'dir: işlem sürerken "yükleniyor", başarısız olursa
/// hatayı (her zaman bir `AppFailure`) taşır. Ekran bu durumu dinleyerek
/// düğmeyi kilitler ve hata mesajını gösterir.
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> signIn({required String email, required String password}) {
    return _run(
      () => ref
          .read(authServiceProvider)
          .signIn(email: email, password: password),
    );
  }

  /// Hesabı açar ve `users` kaydını oluşturur. Kayıt her zaman üye rolüyle
  /// oluşur (BR-AUTH-01). Hesap açılıp `users` kaydı yazılamazsa hata
  /// gösterilir; sonraki açılışta kayıt yeniden oluşturulur (BR-AUTH-05).
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _run(() async {
      final user = await ref
          .read(authServiceProvider)
          .register(email: email, password: password, fullName: fullName);
      await ref
          .read(userRepositoryProvider)
          .createUser(uid: user.uid, email: email, fullName: fullName);
    });
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(
      () => ref.read(authServiceProvider).sendPasswordResetEmail(email),
    );
  }

  Future<bool> signOut() {
    return _run(() => ref.read(authServiceProvider).signOut());
  }

  /// Oturum var ama `users` kaydı yoksa kaydı, Authentication hesabındaki
  /// e-posta ve görünen adla yeniden oluşturur.
  // BR-AUTH-05
  Future<bool> recreateMissingUserRecord() {
    return _run(() async {
      final account = ref.read(authServiceProvider).currentUser;
      if (account == null) return;
      final email = account.email ?? '';
      final displayName = account.displayName?.trim() ?? '';
      await ref
          .read(userRepositoryProvider)
          .createUser(
            uid: account.uid,
            email: email,
            // Görünen ad yazılamadıysa e-postanın baş kısmı kullanılır.
            fullName: displayName.isNotEmpty
                ? displayName
                : email.split('@').first,
          );
    });
  }

  Future<bool> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    try {
      await action();
      if (ref.mounted) state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      if (ref.mounted) state = AsyncError(mapFailure(error), stackTrace);
      return false;
    }
  }
}
