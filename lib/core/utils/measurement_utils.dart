// P-11.1, P-11.2, P-13.6 – Vücut ölçümü: arayüzden ve Firebase'den bağımsız saf
// işlevler
import 'dart:math' as math;

import '../../models/body_measurement.dart';
import '../../models/enums.dart';
import '../constants/app_strings.dart';
import 'validators.dart';

/// Grafikte ve özet kartında gösterilen ölçüm türleri.
enum MeasurementMetric {
  weight('Kilo', 'kg'),
  bodyFat('Yağ oranı', '%'),
  muscleMass('Kas kütlesi', 'kg'),
  chest('Göğüs', 'cm'),
  waist('Bel', 'cm'),
  hip('Kalça', 'cm'),
  arm('Kol', 'cm'),
  thigh('Bacak', 'cm');

  const MeasurementMetric(this.label, this.unit);

  final String label;
  final String unit;

  /// Ölçümde bu türün değeri; girilmemişse null.
  double? valueOf(BodyMeasurement measurement) {
    return switch (this) {
      MeasurementMetric.weight => measurement.weightKg,
      MeasurementMetric.bodyFat => measurement.bodyFatPercent,
      MeasurementMetric.muscleMass => measurement.muscleMassKg,
      MeasurementMetric.chest => measurement.chestCm,
      MeasurementMetric.waist => measurement.waistCm,
      MeasurementMetric.hip => measurement.hipCm,
      MeasurementMetric.arm => measurement.armCm,
      MeasurementMetric.thigh => measurement.thighCm,
    };
  }

  /// Değerin birimiyle yazılışı: "72,5 kg", "%18,5", "94 cm"
  /// (docs/05, Bölüm 10).
  String format(double value) {
    final number = MeasurementUtils.formatNumber(value);
    return this == MeasurementMetric.bodyFat ? '%$number' : '$number $unit';
  }
}

/// Grafikteki bir nokta: ölçüm tarihi ve değer.
typedef ChartPoint = ({DateTime date, double value});

/// Ölçüm modülünün saf işlevleri.
abstract final class MeasurementUtils {
  /// Sayının Türkçe yazılışı: 72.0 → "72", 72.5 → "72,5".
  static String formatNumber(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString().replaceAll('.', ',');
  }

  /// Grafiğin noktaları: ölçüm tarihine göre eskiden yeniye. Seçilen türün
  /// değeri girilmemiş ölçümler atlanır; o tarih için nokta çizilmez. Aynı
  /// güne ait birden fazla ölçüm varsa hepsi yer alır.
  // BR-MSR-02, BR-MSR-06
  static List<ChartPoint> chartPoints(
    Iterable<BodyMeasurement> measurements,
    MeasurementMetric metric,
  ) {
    final sorted = measurements.toList()
      ..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));
    return [
      for (final measurement in sorted)
        if (metric.valueOf(measurement) != null)
          (date: measurement.measuredAt, value: metric.valueOf(measurement)!),
    ];
  }

  /// Ölçümü yalnızca kaydı giren kişi düzenleyebilir ve silebilir. Üye
  /// antrenörünün, antrenör üyenin girdiği ölçümü değiştiremez.
  // BR-MSR-03
  static bool canModify(BodyMeasurement measurement, String? currentUserId) =>
      currentUserId != null && measurement.recordedBy == currentUserId;

  /// Kaydı kimin girdiği, ekrandaki kullanıcıya göre: kendi girdiyse "Siz";
  /// üyenin ekranında antrenörün kaydı "Antrenörünüz"; antrenörün ekranında
  /// üyenin kaydı "Üye", başka bir antrenörün kaydı "Antrenör".
  static String recorderLabel(
    BodyMeasurement measurement,
    String? currentUserId,
  ) {
    if (measurement.recordedBy == currentUserId) return 'Siz';
    if (measurement.recordedByRole == UserRole.member) return 'Üye';
    return measurement.memberId == currentUserId ? 'Antrenörünüz' : 'Antrenör';
  }

  // P-11.2
  /// Grafiğin yatay ekseninde tarihi yazılacak noktaların sırası: ilk ve son
  /// nokta her zaman; araya [capacity] elverdiği kadar, eşit aralıklarla.
  /// Böylece dar ekranda tarih etiketleri üst üste binmez.
  static Set<int> labelIndexes(int count, int capacity) {
    if (count <= 0) return const {};
    final shown = math.min(count, math.max(2, capacity));
    if (shown == 1) return const {0};
    return {
      for (var k = 0; k < shown; k++) (k * (count - 1) / (shown - 1)).round(),
    };
  }

  // P-11.2
  /// Grafiğin dikey eksenindeki çizgilerin aralığı. 1, 2, 5 ve bunların onluk
  /// katlarından, [low]–[high] arasını dörde en yakın sayıda parçaya bölen
  /// seçilir; böylece eksende okunaklı, yuvarlak değerler yazar.
  ///
  /// P-13.6: [minStep] verilirse aralık ondan küçük olmaz. Sayım gösteren
  /// grafiklerde 1 verilir; yoksa eksende yarım adımlar (0,5) yuvarlanıp aynı
  /// sayı iki kez yazardı.
  static double axisStep(double low, double high, {double minStep = 0}) {
    final range = high - low;
    if (range <= 0) return math.max(1, minStep);
    final magnitude = math
        .pow(10, (math.log(range / 4) / math.ln10).floor())
        .toDouble();
    var best = magnitude;
    for (final factor in const [2, 5, 10]) {
      final candidate = factor * magnitude;
      // Eşitlikte büyük adım seçilir (daha az, daha seyrek çizgi).
      if ((range / candidate - 4).abs() <= (range / best - 4).abs()) {
        best = candidate;
      }
    }
    return math.max(best, minStep);
  }

  // P-11.2
  /// Seçilen güne [time] saatini ekler. Ölçüm tarihiyle birlikte giriliş saati
  /// de saklanır; aynı güne ait ölçümler giriliş sırasıyla dizilir.
  static DateTime withTimeOf(DateTime day, DateTime time) => DateTime(
    day.year,
    day.month,
    day.day,
    time.hour,
    time.minute,
    time.second,
  );

  /// Ölçümde girilmiş değerler, sabit sırayla ve birimleriyle.
  static List<({MeasurementMetric metric, String text})> valuesOf(
    BodyMeasurement measurement,
  ) => [
    for (final metric in MeasurementMetric.values)
      if (metric.valueOf(measurement) != null)
        (metric: metric, text: metric.format(metric.valueOf(measurement)!)),
  ];
}

/// Ölçüm formunun doğrulayıcıları (docs/modules/measurement.md, Bölüm 6).
abstract final class MeasurementValidators {
  static const String futureDateMessage = 'Ölçüm tarihi gelecekte olamaz.';

  /// Ölçüm tarihi zorunludur; bugün ya da geçmişte olabilir.
  // BR-MSR-01
  static String? date(DateTime? value, DateTime now) {
    if (value == null) return AppStrings.validationRequired;
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(value.year, value.month, value.day);
    return day.isAfter(today) ? futureDateMessage : null;
  }

  /// Kilo: zorunlu, 20–300 kg.
  static String? weight(String? value) =>
      Validators.numberRange(value, 20, 300);

  /// Yağ oranı: isteğe bağlı, %2–70.
  static String? bodyFat(String? value) =>
      Validators.numberRange(value, 2, 70, isRequired: false);

  /// Kas kütlesi: isteğe bağlı, 5–150 kg.
  static String? muscleMass(String? value) =>
      Validators.numberRange(value, 5, 150, isRequired: false);

  /// Çevre ölçümleri: isteğe bağlı, 10–250 cm.
  static String? circumference(String? value) =>
      Validators.numberRange(value, 10, 250, isRequired: false);

  static String? note(String? value) => Validators.maxLength(value, 200);

  // P-11.2
  /// Ölçüm türünün form doğrulayıcısı.
  static String? Function(String?) forMetric(MeasurementMetric metric) {
    return switch (metric) {
      MeasurementMetric.weight => weight,
      MeasurementMetric.bodyFat => bodyFat,
      MeasurementMetric.muscleMass => muscleMass,
      MeasurementMetric.chest ||
      MeasurementMetric.waist ||
      MeasurementMetric.hip ||
      MeasurementMetric.arm ||
      MeasurementMetric.thigh => circumference,
    };
  }
}
