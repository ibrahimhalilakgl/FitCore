// P-13.1 – Rapor sorgularının kayıt sınırı
import '../constants/app_constants.dart';
import '../constants/app_strings.dart';
import '../errors/app_failure.dart';

/// Bir rapor sorgusu en fazla [AppConstants.reportMaxRecords] kayıt okur.
// BR-DSH-07
abstract final class ReportLimits {
  /// Sorguya verilen sınır: izin verilenin bir fazlası. O kadar kayıt
  /// gelirse aralık çok geniştir.
  static const int queryLimit = AppConstants.reportMaxRecords + 1;

  /// Kayıt sayısı sınırı aşıyorsa "Seçilen aralık çok geniş; daha kısa bir
  /// aralık seçin." hatasını verir; aşmıyorsa kayıtları döndürür.
  static List<T> ensureWithin<T>(List<T> records) {
    if (records.length > AppConstants.reportMaxRecords) {
      throw const ValidationFailure(AppStrings.reportTooWide);
    }
    return records;
  }
}
