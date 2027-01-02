// P-1.2, P-3.4 – Ortak arayüz metinleri ve hata mesajları

/// Birden fazla ekranda yinelenen metinler burada durur (docs/03, Bölüm 8).
/// Ekrana özgü metinler ilgili ekranın kendi dosyasındadır.
abstract final class AppStrings {
  static const String appName = 'YeniFit';

  // Ortak düğme metinleri (docs/05, Bölüm 4 ve 12)
  static const String save = 'Kaydet';
  static const String cancel = 'Vazgeç';
  static const String retry = 'Yeniden dene';

  // P-13.1
  static const String reportTooWide =
      'Seçilen aralık çok geniş; daha kısa bir aralık seçin.';
  static const String approve = 'Onayla';
  static const String reject = 'Reddet';
  static const String cancelAction = 'İptal et';
  static const String seeAll = 'Tümünü gör';
  static const String logout = 'Çıkış yap';

  // P-3.4: alt menünün son sekmesi
  static const String menu = 'Menü';

  // Ortak durum metinleri (docs/05, Bölüm 5 ve 6)
  static const String noSearchResults = 'Aramanızla eşleşen kayıt bulunamadı.';
  static const String optionalSuffix = '(isteğe bağlı)';

  // Ortak hata mesajları (docs/03, Bölüm 7)
  static const String errorPermission = 'Bu işlem için yetkiniz yok.';
  static const String errorNetwork =
      'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip yeniden '
      'deneyin.';
  static const String errorNotFound = 'Kayıt bulunamadı.';

  // P-3.4: yetkisi olmayan ekrana gidilmek istendiğinde (docs/03, Bölüm 5)
  static const String errorNoAccess = 'Bu sayfaya erişim yetkiniz yok.';
  static const String errorUnknown =
      'Beklenmeyen bir hata oluştu. Lütfen yeniden deneyin.';

  // Kimlik doğrulama hata mesajları (docs/06, Bölüm 2.5)
  static const String authInvalidCredentials = 'E-posta ya da şifre hatalı.';
  static const String authEmailInUse =
      'Bu e-posta adresiyle zaten bir hesap var.';
  static const String authWeakPassword =
      'Şifre çok zayıf. En az 8 karakter, bir harf ve bir rakam kullanın.';
  static const String authUserDisabled = 'Hesabınız devre dışı bırakılmış.';
  static const String authTooManyRequests =
      'Çok fazla deneme yapıldı. Lütfen biraz sonra yeniden deneyin.';
  static const String authRequiresRecentLogin =
      'Bu işlem için yeniden giriş yapmanız gerekiyor.';

  // Doğrulama mesajları (docs/05, Bölüm 6)
  static const String validationRequired = 'Bu alan zorunludur.';
  static const String validationEmail = 'Geçerli bir e-posta adresi girin.';
  static const String validationPassword =
      'Şifre en az 8 karakter olmalı, en az bir harf ve bir rakam '
      'içermelidir.';
  static const String validationPasswordMismatch = 'Şifreler eşleşmiyor.';
  static const String validationFullName =
      'Ad soyad en az 3 karakter olmalıdır.';
  static const String validationPhone =
      'Telefon numarasını başında 0 olmadan 10 hane olarak girin.';
  static const String validationEndBeforeStart =
      'Bitiş, başlangıçtan sonra olmalıdır.';

  /// Sayı aralık dışında. Sınırlar, gösterilecek biçimde metin olarak verilir.
  static String validationNumberRange(String min, String max) =>
      'Değer $min ile $max arasında olmalıdır.';

  /// Metin çok uzun.
  static String validationMaxLength(int max) =>
      'En fazla $max karakter girebilirsiniz.';
}
