// P-1.2 – Firebase hatalarını AppFailure türlerine çevirme
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;

import '../constants/app_strings.dart';
import 'app_failure.dart';

/// Yakalanan herhangi bir hatayı kullanıcıya gösterilebilir bir [AppFailure]'a
/// çevirir. Repository'ler `catch` bloklarında bunu çağırır.
AppFailure mapFailure(Object error) {
  if (error is AppFailure) return error;
  // FirebaseAuthException da bir FirebaseException'dır; önce o denetlenir.
  if (error is FirebaseAuthException) return _mapAuthCode(error.code);
  if (error is FirebaseException) return _mapFirebaseCode(error.code);
  if (error is TimeoutException) return const NetworkFailure();
  return const UnknownFailure();
}

/// Authentication hata kodları (docs/06, Bölüm 2.5).
AppFailure _mapAuthCode(String code) {
  switch (code) {
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
      // Hangisinin yanlış olduğu bilerek söylenmez.
      return const AuthFailure(AppStrings.authInvalidCredentials);
    case 'invalid-email':
      return const AuthFailure(AppStrings.validationEmail);
    case 'email-already-in-use':
      return const AuthFailure(AppStrings.authEmailInUse);
    case 'weak-password':
      return const AuthFailure(AppStrings.authWeakPassword);
    case 'user-disabled':
      return const AuthFailure(AppStrings.authUserDisabled);
    case 'too-many-requests':
      return const AuthFailure(AppStrings.authTooManyRequests);
    case 'requires-recent-login':
      return const AuthFailure(AppStrings.authRequiresRecentLogin);
    case 'network-request-failed':
      return const NetworkFailure();
    default:
      return const UnknownFailure();
  }
}

/// Firestore ve diğer Firebase hata kodları (docs/03, Bölüm 7).
AppFailure _mapFirebaseCode(String code) {
  switch (code) {
    case 'permission-denied':
      return const PermissionFailure();
    case 'unavailable':
    case 'deadline-exceeded':
    case 'network-request-failed':
      return const NetworkFailure();
    case 'not-found':
      return const NotFoundFailure();
    default:
      return const UnknownFailure();
  }
}
