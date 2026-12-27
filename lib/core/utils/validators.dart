// P-1.4 – Form doğrulayıcıları (docs/05, Bölüm 6)
import '../constants/app_strings.dart';

/// Form alanlarının ortak doğrulama kuralları. Her metot değer geçerliyse
/// null, değilse alanın altında gösterilecek Türkçe mesajı döndürür; bu
/// yüzden `TextFormField.validator` ile doğrudan kullanılabilir.
abstract final class Validators {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digit = RegExp(r'\d');
  static final RegExp _phone = RegExp(r'^[1-9]\d{9}$');
  static final RegExp _decimal = RegExp(r'^-?\d+([.,]\d+)?$');

  static String? requiredField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.validationRequired;
    }
    return null;
  }

  static String? email(String? value) {
    final missing = requiredField(value);
    if (missing != null) return missing;
    if (!_email.hasMatch(value!.trim())) return AppStrings.validationEmail;
    return null;
  }

  /// En az 8 karakter, en az bir harf ve bir rakam.
  static String? password(String? value) {
    if (value == null || value.isEmpty) return AppStrings.validationRequired;
    final valid =
        value.length >= 8 && _letter.hasMatch(value) && _digit.hasMatch(value);
    return valid ? null : AppStrings.validationPassword;
  }

  /// Şifre tekrarı, [other] ile verilen ilk şifreyle aynı olmalıdır.
  static String? confirmPassword(String? value, String? other) {
    if (value == null || value.isEmpty) return AppStrings.validationRequired;
    if (value != other) return AppStrings.validationPasswordMismatch;
    return null;
  }

  /// 3–60 karakter.
  static String? fullName(String? value) {
    final missing = requiredField(value);
    if (missing != null) return missing;
    final length = value!.trim().length;
    if (length < 3) return AppStrings.validationFullName;
    if (length > 60) return AppStrings.validationMaxLength(60);
    return null;
  }

  /// İsteğe bağlıdır; girildiyse başında 0 olmadan 10 hane olmalıdır.
  static String? phone(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return _phone.hasMatch(text) ? null : AppStrings.validationPhone;
  }

  /// Sayı [min] ile [max] arasında (sınırlar dahil) olmalıdır. [isRequired]
  /// false ise boş değer kabul edilir.
  static String? numberRange(
    String? value,
    num min,
    num max, {
    bool isRequired = true,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return isRequired ? AppStrings.validationRequired : null;
    final number = parseDecimal(text);
    if (number == null || number < min || number > max) {
      return AppStrings.validationNumberRange(
        _formatNumber(min),
        _formatNumber(max),
      );
    }
    return null;
  }

  static String? maxLength(String? value, int max) {
    if (value != null && value.trim().length > max) {
      return AppStrings.validationMaxLength(max);
    }
    return null;
  }

  /// Metin en az [min] karakter olmalıdır; mesajı çağıran verir, çünkü her
  /// alanın mesajı farklıdır ("Ret nedeni en az 10 karakter olmalıdır.").
  static String? minLength(String? value, int min, String message) {
    if ((value?.trim().length ?? 0) < min) return message;
    return null;
  }

  /// Metni sayıya çevirir; virgül ve noktayı ondalık ayırıcı olarak kabul
  /// eder ("72,5" ve "72.5"). Sayı değilse null döner.
  static double? parseDecimal(String value) {
    final text = value.trim();
    if (!_decimal.hasMatch(text)) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  /// Sınır değerini mesajda Türkçe biçimiyle gösterir: 30 → "30", 2.5 → "2,5".
  static String _formatNumber(num value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString().replaceAll('.', ',');
  }
}
