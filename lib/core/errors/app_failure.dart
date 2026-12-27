// P-1.2 – Uygulamanın hata türleri (docs/03, Bölüm 7)
import '../constants/app_strings.dart';

/// Ekranların gördüğü tek hata ailesi. Repository'ler Firebase hatalarını bu
/// türlere çevirir; ekranlar Firebase hata kodlarını bilmez.
///
/// `sealed` olduğu için yedi alt tür dışında tür tanımlanamaz ve `switch`
/// ifadeleri bütün türleri ele almak zorundadır.
sealed class AppFailure implements Exception {
  const AppFailure(this.message);

  /// Kullanıcıya gösterilecek Türkçe mesaj.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Giriş, kayıt ve şifre işlemlerindeki hatalar. Mesaj hata koduna göre
/// seçilir (docs/06, Bölüm 2.5).
final class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

/// Security Rules isteği reddetti.
final class PermissionFailure extends AppFailure {
  const PermissionFailure([super.message = AppStrings.errorPermission]);
}

/// Bağlantı yok ya da zaman aşımı.
final class NetworkFailure extends AppFailure {
  const NetworkFailure([super.message = AppStrings.errorNetwork]);
}

/// Kayıt bulunamadı.
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure([super.message = AppStrings.errorNotFound]);
}

/// Kayıt zaten var (dolu randevu saati, yinelenen değerlendirme). Mesajı
/// işlemi yapan kod verir.
final class ConflictFailure extends AppFailure {
  const ConflictFailure(super.message);
}

/// İş kuralı ihlali. Mesaj, ihlal edilen kuralın kendi mesajıdır.
final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

/// Yukarıdakilere uymayan her hata.
final class UnknownFailure extends AppFailure {
  const UnknownFailure([super.message = AppStrings.errorUnknown]);
}
