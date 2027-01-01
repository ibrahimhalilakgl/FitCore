// P-10.1 – Takviye kataloğu: arayüzden ve Firebase'den bağımsız saf işlevler
import '../../models/enums.dart';
import '../../models/supplement.dart';
import 'formatters.dart';
import 'validators.dart';

/// Takviye modülünün saf işlevleri.
abstract final class SupplementUtils {
  /// Takviyeleri ada (içinde geçen metin) ve kategoriye göre süzer; ada göre
  /// sıralar. [activeOnly] true ise pasif takviyeler çıkarılır (plana kalem
  /// eklerken).
  // BR-SUP-01
  static List<Supplement> filterSupplements(
    Iterable<Supplement> supplements, {
    String search = '',
    SupplementCategory? category,
    bool activeOnly = false,
  }) {
    final key = Formatters.searchKey(search);
    return [
      for (final supplement in supplements)
        if ((key.isEmpty || supplement.nameLower.contains(key)) &&
            (category == null || supplement.category == category) &&
            (!activeOnly || supplement.isActive))
          supplement,
    ]..sort((a, b) => a.nameLower.compareTo(b.nameLower));
  }
}

/// Takviye ve takviye planı formlarının doğrulayıcıları
/// (docs/modules/supplement.md, Bölüm 6).
abstract final class SupplementValidators {
  static const String nameMessage =
      'Takviye adı 2 ile 60 karakter arasında olmalıdır.';
  static const String defaultDosageMessage = 'Önerilen dozu girin.';

  static String? name(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 2 || length > 60 ? nameMessage : null;
  }

  /// Önerilen doz: zorunlu, en fazla 50 karakter.
  static String? defaultDosage(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 1 || length > 50 ? defaultDosageMessage : null;
  }

  /// Açıklama ve uyarı metni: isteğe bağlı, en fazla 500 karakter.
  static String? longText(String? value) => Validators.maxLength(value, 500);
}
