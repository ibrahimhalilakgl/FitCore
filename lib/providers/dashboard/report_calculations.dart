// P-13.1 – Rapor hesapları: arayüzden ve Firebase'den bağımsız saf işlevler
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/membership_utils.dart';
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../models/gym_visit.dart';
import '../../models/membership.dart';
import '../../models/payment.dart';

/// Raporun tarih aralığı: [start] ilk günün ilk anı, [end] son günün son
/// anıdır; iki gün de aralığa dahildir.
typedef ReportRange = ({DateTime start, DateTime end});

/// Rapor ekranındaki tarih aralığı seçenekleri.
enum ReportPreset {
  thisMonth('Bu ay'),
  lastMonth('Geçen ay'),
  lastThreeMonths('Son 3 ay'),
  custom('Özel aralık');

  const ReportPreset(this.label);

  final String label;
}

/// Bir günün ya da ayın tutarı; [date] günün ya da ayın ilk anıdır.
typedef PeriodAmount = ({DateTime date, double amount});

/// Bir günün ya da ayın kayıt sayısı; [date] günün ya da ayın ilk anıdır.
typedef PeriodCount = ({DateTime date, int count});

/// Bir paketin aralıktaki satışı.
typedef PackageSales = ({String packageName, int count, double amount});

/// Bir antrenörün aralıktaki randevuları.
typedef TrainerAppointments = ({
  String trainerName,
  int completed,
  int noShow,
  int cancelled,
});

abstract final class ReportCalculations {
  /// Gelir grafiği bu gün sayısına kadar günlük, daha uzun aralıkta aylıktır.
  static const int dailyChartMaxDays = 31;

  static const String endBeforeStartMessage =
      'Bitiş, başlangıçtan sonra olmalıdır.';
  static const String tooLongMessage =
      'En fazla bir yıllık aralık seçebilirsiniz.';
  static const String tooWideMessage = AppStrings.reportTooWide;
  static const String noRecordsMessage = 'Bu aralıkta kayıt yok';

  // --- Tarih aralığı

  /// İki günü kapsayan aralık: başlangıç gününün ilk anından bitiş gününün
  /// son anına.
  static ReportRange rangeOf(DateTime startDay, DateTime endDay) => (
    start: MembershipUtils.startOfDay(startDay),
    end: MembershipUtils.endOfDay(endDay),
  );

  /// "Bu ay", "Geçen ay" ve "Son 3 ay" aralıkları. "Bugün" ve ay sınırları
  /// [now] değerinin (cihazın yerel saati) gününe göre belirlenir.
  ///
  /// - Bu ay: ayın ilk gününden bugüne.
  /// - Geçen ay: önceki ayın ilk gününden son gününe.
  /// - Son 3 ay: içinde bulunulan ay ile önceki iki ay.
  // BR-DSH-05
  static Map<ReportPreset, ReportRange> dateRangePresets(DateTime now) {
    // DateTime ay ve gün taşmalarını kendisi düzeltir: 2027'nin 0. ayı Aralık
    // 2026'dır; bir ayın 0. günü önceki ayın son günüdür.
    return {
      ReportPreset.thisMonth: rangeOf(DateTime(now.year, now.month), now),
      ReportPreset.lastMonth: rangeOf(
        DateTime(now.year, now.month - 1),
        DateTime(now.year, now.month, 0),
      ),
      ReportPreset.lastThreeMonths: rangeOf(
        DateTime(now.year, now.month - 2),
        now,
      ),
    };
  }

  /// Aralığın kapsadığı gün sayısı (iki uç dahil).
  static int dayCount(ReportRange range) =>
      MembershipUtils.calendarDaysBetween(range.start, range.end) + 1;

  /// Özel aralığın hatası; aralık geçerliyse null. Bitiş başlangıçtan önce
  /// ve bugünden sonra olamaz; aralık en fazla 366 gündür.
  // BR-DSH-07
  static String? rangeError(DateTime startDay, DateTime endDay, DateTime now) {
    final start = MembershipUtils.startOfDay(startDay);
    final end = MembershipUtils.startOfDay(endDay);
    if (end.isBefore(start) || end.isAfter(MembershipUtils.startOfDay(now))) {
      return endBeforeStartMessage;
    }
    if (dayCount(rangeOf(start, end)) > AppConstants.reportMaxDays) {
      return tooLongMessage;
    }
    return null;
  }

  /// Sorgulara verilen üst sınır (hariç): aralığın son gününü izleyen günün
  /// ilk anı.
  static DateTime endExclusive(ReportRange range) =>
      DateTime(range.end.year, range.end.month, range.end.day + 1);

  /// Grafik günlük mü çizilir: 31 güne kadar günlük, daha uzun aralıkta aylık.
  static bool isDaily(ReportRange range) =>
      dayCount(range) <= dailyChartMaxDays;

  /// Aralıktaki günler, eskiden yeniye.
  static List<DateTime> daysOf(ReportRange range) => [
    for (var index = 0; index < dayCount(range); index++)
      DateTime(range.start.year, range.start.month, range.start.day + index),
  ];

  /// Aralığın dokunduğu aylar (her ayın ilk günü), eskiden yeniye.
  static List<DateTime> monthsOf(ReportRange range) {
    final months = <DateTime>[];
    var month = DateTime(range.start.year, range.start.month);
    final last = DateTime(range.end.year, range.end.month);
    while (!month.isAfter(last)) {
      months.add(month);
      month = DateTime(month.year, month.month + 1);
    }
    return months;
  }

  static DateTime _dayOf(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime _monthOf(DateTime value) => DateTime(value.year, value.month);

  static bool _contains(ReportRange range, DateTime value) =>
      !value.isBefore(range.start) && !value.isAfter(range.end);

  // --- Gelir

  /// Gelire katılan ödemeler: yalnızca tamamlananlar; iptal edilenler
  /// katılmaz.
  // BR-DSH-03
  static Iterable<Payment> completed(Iterable<Payment> payments) =>
      payments.where((payment) => payment.status == PaymentStatus.completed);

  /// İptal edilmemiş ödemelerin toplamı.
  // BR-DSH-03
  static double totalRevenue(Iterable<Payment> payments) =>
      completed(payments).fold(0, (total, payment) => total + payment.amount);

  /// Günlere göre gelir; ödeme olmayan günler sıfır olarak yer alır.
  // BR-DSH-03
  static List<PeriodAmount> revenueByDay(
    Iterable<Payment> payments,
    ReportRange range,
  ) {
    final totals = <DateTime, double>{};
    for (final payment in completed(payments)) {
      if (!_contains(range, payment.paidAt)) continue;
      final day = _dayOf(payment.paidAt);
      totals[day] = (totals[day] ?? 0) + payment.amount;
    }
    return [
      for (final day in daysOf(range)) (date: day, amount: totals[day] ?? 0),
    ];
  }

  /// Aylara göre gelir; ödeme olmayan aylar sıfır olarak yer alır.
  // BR-DSH-03
  static List<PeriodAmount> revenueByMonth(
    Iterable<Payment> payments,
    ReportRange range,
  ) {
    final totals = <DateTime, double>{};
    for (final payment in completed(payments)) {
      if (!_contains(range, payment.paidAt)) continue;
      final month = _monthOf(payment.paidAt);
      totals[month] = (totals[month] ?? 0) + payment.amount;
    }
    return [
      for (final month in monthsOf(range))
        (date: month, amount: totals[month] ?? 0),
    ];
  }

  /// Ödeme yöntemine göre gelir; üç yöntem de her zaman yer alır.
  // BR-DSH-03
  static Map<PaymentMethod, double> revenueByMethod(
    Iterable<Payment> payments,
  ) {
    final totals = {for (final method in PaymentMethod.values) method: 0.0};
    for (final payment in completed(payments)) {
      totals[payment.method] = totals[payment.method]! + payment.amount;
    }
    return totals;
  }

  // --- Üyelik

  /// Pakete göre satış: paket adı, adet ve tutar; tutarı büyük olan üstte.
  /// Tutar, üyeliğe kopyalanan paket fiyatıdır.
  static List<PackageSales> salesByPackage(Iterable<Membership> memberships) {
    final counts = <String, int>{};
    final amounts = <String, double>{};
    for (final membership in memberships) {
      final name = membership.packageName;
      counts[name] = (counts[name] ?? 0) + 1;
      amounts[name] = (amounts[name] ?? 0) + membership.price;
    }
    return [
      for (final name in counts.keys)
        (packageName: name, count: counts[name]!, amount: amounts[name]!),
    ]..sort((a, b) {
      final byAmount = b.amount.compareTo(a.amount);
      return byAmount != 0 ? byAmount : a.packageName.compareTo(b.packageName);
    });
  }

  /// Geçerli üyeliği olan üye sayısı. Yalnızca durum alanına bakılmaz: durumu
  /// "active" olsa da bitişi geçmiş ya da başlangıcı gelmemiş üyelik
  /// sayılmaz. Bir üye birden fazla üyeliği olsa da bir kez sayılır.
  // BR-DSH-04, BR-MBR-07
  static int activeMemberCount(Iterable<Membership> memberships, DateTime now) {
    return {
      for (final membership in memberships)
        if (MembershipUtils.isCurrentlyValid(membership, now))
          membership.memberId,
    }.length;
  }

  // --- Sayım serileri

  /// Günlere göre kayıt sayısı; kayıt olmayan günler sıfır olarak yer alır.
  static List<PeriodCount> countByDay(
    Iterable<DateTime> dates,
    ReportRange range,
  ) {
    final counts = <DateTime, int>{};
    for (final date in dates) {
      if (!_contains(range, date)) continue;
      final day = _dayOf(date);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    return [
      for (final day in daysOf(range)) (date: day, count: counts[day] ?? 0),
    ];
  }

  /// Aylara göre kayıt sayısı; kayıt olmayan aylar sıfır olarak yer alır.
  static List<PeriodCount> countByMonth(
    Iterable<DateTime> dates,
    ReportRange range,
  ) {
    final counts = <DateTime, int>{};
    for (final date in dates) {
      if (!_contains(range, date)) continue;
      final month = _monthOf(date);
      counts[month] = (counts[month] ?? 0) + 1;
    }
    return [
      for (final month in monthsOf(range))
        (date: month, count: counts[month] ?? 0),
    ];
  }

  /// Günlere göre giriş sayısı; giriş olmayan günler sıfır olarak yer alır.
  static List<PeriodCount> visitsByDay(
    Iterable<GymVisit> visits,
    ReportRange range,
  ) => countByDay([for (final visit in visits) visit.checkInAt], range);

  // --- Randevu

  /// Antrenör başına randevu: tamamlanan, gelmedi ve iptal sayıları; antrenör
  /// adına göre sıralı. Bu üç durum dışındaki randevular sayılmaz; hiçbiri
  /// olmayan antrenör tabloda yer almaz.
  static List<TrainerAppointments> appointmentsByTrainer(
    Iterable<Appointment> appointments,
  ) {
    final names = <String, String>{};
    final counts = <String, Map<AppointmentStatus, int>>{};
    const counted = {
      AppointmentStatus.completed,
      AppointmentStatus.noShow,
      AppointmentStatus.cancelled,
    };
    for (final appointment in appointments) {
      if (!counted.contains(appointment.status)) continue;
      names[appointment.trainerId] = appointment.trainerName;
      final row = counts.putIfAbsent(appointment.trainerId, () => {});
      row[appointment.status] = (row[appointment.status] ?? 0) + 1;
    }
    return [
      for (final id in counts.keys)
        (
          trainerName: names[id]!,
          completed: counts[id]![AppointmentStatus.completed] ?? 0,
          noShow: counts[id]![AppointmentStatus.noShow] ?? 0,
          cancelled: counts[id]![AppointmentStatus.cancelled] ?? 0,
        ),
    ]..sort((a, b) => a.trainerName.compareTo(b.trainerName));
  }

  /// Tamamlanan randevu sayısı.
  static int completedAppointmentCount(Iterable<Appointment> appointments) =>
      appointments
          .where((item) => item.status == AppointmentStatus.completed)
          .length;
}
