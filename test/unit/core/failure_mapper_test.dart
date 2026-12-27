// P-1.2 – Hata çevirisinin testi (AC-1.11)
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/errors/failure_mapper.dart';

/// FirebaseAuthException'ın kurucusu korumalıdır; testte alt sınıfla üretilir.
class _AuthError extends FirebaseAuthException {
  _AuthError(String code) : super(code: code);
}

FirebaseException _firestoreError(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  // docs/06 Bölüm 2.5'teki tablo.
  const authMessages = {
    'invalid-credential': 'E-posta ya da şifre hatalı.',
    'wrong-password': 'E-posta ya da şifre hatalı.',
    'user-not-found': 'E-posta ya da şifre hatalı.',
    'invalid-email': 'Geçerli bir e-posta adresi girin.',
    'email-already-in-use': 'Bu e-posta adresiyle zaten bir hesap var.',
    'weak-password':
        'Şifre çok zayıf. En az 8 karakter, bir harf ve bir rakam kullanın.',
    'user-disabled': 'Hesabınız devre dışı bırakılmış.',
    'too-many-requests':
        'Çok fazla deneme yapıldı. Lütfen biraz sonra yeniden deneyin.',
    'requires-recent-login': 'Bu işlem için yeniden giriş yapmanız gerekiyor.',
  };

  for (final entry in authMessages.entries) {
    test('AC-1.11 ${entry.key} kodu dokümandaki mesaja çevrilir', () {
      final failure = mapFailure(_AuthError(entry.key));
      expect(failure, isA<AuthFailure>());
      expect(failure.message, entry.value);
    });
  }

  test('AC-1.11 network-request-failed kodu bağlantı hatasına çevrilir', () {
    final failure = mapFailure(_AuthError('network-request-failed'));
    expect(failure, isA<NetworkFailure>());
    expect(
      failure.message,
      'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip yeniden '
      'deneyin.',
    );
  });

  test('AC-1.11 tanınmayan kimlik doğrulama kodu genel mesaja çevrilir', () {
    final failure = mapFailure(_AuthError('operation-not-allowed'));
    expect(failure, isA<UnknownFailure>());
    expect(
      failure.message,
      'Beklenmeyen bir hata oluştu. Lütfen yeniden deneyin.',
    );
  });

  test('AC-1.11 permission-denied kodu PermissionFailure olur', () {
    final failure = mapFailure(_firestoreError('permission-denied'));
    expect(failure, isA<PermissionFailure>());
    expect(failure.message, 'Bu işlem için yetkiniz yok.');
  });

  test('AC-1.11 unavailable kodu ve zaman aşımı NetworkFailure olur', () {
    expect(mapFailure(_firestoreError('unavailable')), isA<NetworkFailure>());
    expect(
      mapFailure(_firestoreError('deadline-exceeded')),
      isA<NetworkFailure>(),
    );
    expect(mapFailure(TimeoutException('süre doldu')), isA<NetworkFailure>());
  });

  test('AC-1.11 not-found kodu NotFoundFailure, diğerleri UnknownFailure', () {
    final notFound = mapFailure(_firestoreError('not-found'));
    expect(notFound, isA<NotFoundFailure>());
    expect(notFound.message, 'Kayıt bulunamadı.');
    expect(mapFailure(_firestoreError('aborted')), isA<UnknownFailure>());
    expect(mapFailure(StateError('beklenmeyen')), isA<UnknownFailure>());
  });

  test('AC-1.11 zaten AppFailure olan hata değiştirilmeden döner', () {
    const original = ConflictFailure('Bu saat az önce doldu.');
    expect(mapFailure(original), same(original));
  });
}
