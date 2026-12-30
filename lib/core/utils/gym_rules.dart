// P-5.1 – Salon yönetiminin saf iş kuralları ve doğrulayıcıları
import '../constants/app_strings.dart';
import 'validators.dart';

/// Salon başvurusu ve salon ayarları formlarının alan doğrulayıcıları
/// (docs/modules/gym-management.md, Bölüm 6).
abstract final class GymValidators {
  static const String gymNameMessage =
      'Salon adı 3 ile 60 karakter arasında olmalıdır.';
  static const String addressMessage = 'Adres en az 10 karakter olmalıdır.';
  static const String rejectionReasonMessage =
      'Ret nedeni en az 10 karakter olmalıdır.';

  static String? gymName(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 3 || length > 60 ? gymNameMessage : null;
  }

  static String? city(String? value) => Validators.requiredField(value);

  static String? address(String? value) =>
      Validators.minLength(value, 10, addressMessage) ??
      Validators.maxLength(value, 200);

  /// Salon telefonu zorunludur; başında 0 olmadan 10 hane.
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.validationRequired;
    }
    return Validators.phone(value);
  }

  static String? description(String? value) => Validators.maxLength(value, 500);

  static String? rejectionReason(String? value) =>
      Validators.minLength(value, 10, rejectionReasonMessage) ??
      Validators.maxLength(value, 300);
}
