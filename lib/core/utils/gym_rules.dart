// P-5.1, P-5.3, P-5.4 – Salon yönetiminin saf iş kuralları ve doğrulayıcıları
import '../../models/gym.dart';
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

// P-5.3
/// Çalışma saatleriyle ilgili saf yardımcılar.
abstract final class GymHours {
  /// `gyms.workingHours` anahtarlarının Türkçe gün adları.
  static const Map<String, String> dayLabels = {
    'mon': 'Pazartesi',
    'tue': 'Salı',
    'wed': 'Çarşamba',
    'thu': 'Perşembe',
    'fri': 'Cuma',
    'sat': 'Cumartesi',
    'sun': 'Pazar',
  };

  /// [date] gününün anahtarı; Dart'ta pazartesi 1, pazar 7'dir.
  static String dayKey(DateTime date) => DayHours.weekdays[date.weekday - 1];

  /// Bir günün çalışma saati metni: "07:00–23:00" ya da "Kapalı".
  static String rangeText(DayHours? hours) {
    if (hours == null || hours.closed) return 'Kapalı';
    return '${hours.open}–${hours.close}';
  }

  /// Salon listesindeki satır metni: "Bugün 07:00–23:00" ya da "Bugün kapalı".
  static String todayText(Map<String, DayHours> workingHours, DateTime today) {
    final hours = workingHours[dayKey(today)];
    if (hours == null || hours.closed) return 'Bugün kapalı';
    return 'Bugün ${hours.open}–${hours.close}';
  }
}

// P-5.4
/// Salon ayarlarının saf kuralları.
abstract final class GymSettingsRules {
  static const String closingBeforeOpeningMessage =
      'Kapanış saati açılış saatinden sonra olmalıdır.';

  /// Bir PT dersinin seçilebilecek süreleri (dakika).
  static const List<int> sessionDurations = [30, 45, 60, 90];

  /// "HH:mm" metnini gece yarısından itibaren dakikaya çevirir; metin bu
  /// biçimde değilse null döner.
  static int? minutesOf(String time) {
    final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(time);
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour > 23 || minute > 59) return null;
    return hour * 60 + minute;
  }

  /// Saat ve dakikadan "HH:mm" metni üretir.
  static String timeText(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Bir günün saatleri geçerli mi. Kapalı günde saat denetlenmez; açık günde
  /// kapanış açılıştan sonra olmalıdır.
  // BR-GYM-09
  static bool isValidDay(DayHours hours) {
    if (hours.closed) return true;
    final open = minutesOf(hours.open);
    final close = minutesOf(hours.close);
    return open != null && close != null && close > open;
  }

  /// Haftalık çalışma saatlerinde hata varsa mesajını, yoksa null döndürür.
  static String? workingHoursError(Map<String, DayHours> workingHours) {
    for (final day in DayHours.weekdays) {
      final hours = workingHours[day];
      if (hours != null && !isValidDay(hours)) {
        return closingBeforeOpeningMessage;
      }
    }
    return null;
  }
}
