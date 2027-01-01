// P-10.1, P-10.2 – Takviye kataloğu ve planı: arayüzden ve Firebase'den bağımsız
// saf işlevler
import '../../models/enums.dart';
import '../../models/supplement.dart';
import '../../models/supplement_plan.dart';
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

  // P-10.2
  /// Bir planın içerebileceği en fazla kalem sayısı.
  // BR-SUP-04
  static const int maxItems = 10;

  static const String noItemsMessage = 'Plana en az bir takviye ekleyin.';
  static const String tooManyItemsMessage =
      'Bir plan en fazla 10 takviye içerebilir.';
  static const String duplicateItemMessage =
      'Bu takviye aynı kullanım zamanıyla zaten planda var.';

  /// [candidate] kalemi planda zaten var mı: aynı takviye aynı kullanım
  /// zamanıyla iki kez eklenemez. Aynı takviye farklı zamanla eklenebilir.
  /// Düzenlenen kalem kendisiyle karşılaştırılmasın diye [exceptIndex]
  /// verilir.
  // BR-SUP-04
  static bool hasDuplicateItem(
    List<SupplementPlanItem> items,
    SupplementPlanItem candidate, {
    int? exceptIndex,
  }) {
    for (var index = 0; index < items.length; index++) {
      if (index == exceptIndex) continue;
      final item = items[index];
      if (item.supplementId == candidate.supplementId &&
          item.timing == candidate.timing) {
        return true;
      }
    }
    return false;
  }

  /// Kalem listesinde hata varsa mesajını, yoksa null döndürür: bir plan 1
  /// ile 10 arasında kalem içerir ve aynı takviye aynı zamanla yinelenmez.
  // BR-SUP-04
  static String? itemsError(List<SupplementPlanItem> items) {
    if (items.isEmpty) return noItemsMessage;
    if (items.length > maxItems) return tooManyItemsMessage;
    for (var index = 0; index < items.length; index++) {
      if (hasDuplicateItem(items, items[index], exceptIndex: index)) {
        return duplicateItemMessage;
      }
    }
    return null;
  }

  /// Kalemleri kullanım zamanına göre gruplar: Sabah, Antrenman öncesi,
  /// Antrenman sonrası, Yemekle, Akşam sırasıyla. Kalemi olmayan zaman için
  /// grup üretilmez; grup içinde kalemlerin plandaki sırası korunur.
  static List<TimingGroup> groupByTiming(Iterable<SupplementPlanItem> items) {
    return [
      for (final timing in SupplementTiming.values)
        if (items.any((item) => item.timing == timing))
          (
            timing: timing,
            items: [
              for (final item in items)
                if (item.timing == timing) item,
            ],
          ),
    ];
  }

  /// Planları listeleme sırasına dizer: etkin olan üstte, sonra
  /// arşivlenenler; aynı durumdakiler başlangıcı yeni olandan eskiye.
  static List<SupplementPlan> sortPlans(Iterable<SupplementPlan> plans) {
    return plans.toList()..sort((a, b) {
      if (a.status != b.status) return a.status == PlanStatus.active ? -1 : 1;
      return b.startDate.compareTo(a.startDate);
    });
  }
}

/// Aynı kullanım zamanındaki kalemler.
typedef TimingGroup = ({
  SupplementTiming timing,
  List<SupplementPlanItem> items,
});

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

  // P-10.2
  static const String planTitleMessage =
      'Başlık 3 ile 60 karakter arasında olmalıdır.';
  static const String itemDosageMessage = 'Dozu girin.';
  static const String endBeforeStartMessage =
      'Bitiş, başlangıçtan sonra olmalıdır.';

  static String? planTitle(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 3 || length > 60 ? planTitleMessage : null;
  }

  /// Kalem dozu: zorunlu, en fazla 50 karakter. Doz, antrenörün yazdığı metin
  /// olarak saklanır ve gösterilir.
  static String? itemDosage(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 1 || length > 50 ? itemDosageMessage : null;
  }

  /// Kalem notu ve genel not: isteğe bağlı, en fazla 200 karakter.
  static String? note(String? value) => Validators.maxLength(value, 200);

  /// Bitiş tarihi isteğe bağlıdır; girildiyse başlangıçtan sonra olmalıdır.
  static String? endDate(DateTime? end, DateTime start) =>
      end != null && !end.isAfter(start) ? endBeforeStartMessage : null;
}
