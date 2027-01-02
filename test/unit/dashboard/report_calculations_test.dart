// P-13.1 – Rapor hesapları testi (AC-13.1 – AC-13.5)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/providers/dashboard/report_calculations.dart';

import 'report_test_data.dart';

void main() {
  DateTime endOf(int year, int month, int day) =>
      DateTime(year, month, day, 23, 59, 59, 999);

  group('tarih aralıkları', () {
    test('AC-13.4 "Bu ay", "Geçen ay" ve "Son 3 ay" doğru başlangıç ve bitişi '
        'üretir', () {
      final presets = ReportCalculations.dateRangePresets(
        DateTime(2027, 5, 18, 14, 30),
      );

      expect(presets[ReportPreset.thisMonth], (
        start: DateTime(2027, 5),
        end: endOf(2027, 5, 18),
      ));
      expect(presets[ReportPreset.lastMonth], (
        start: DateTime(2027, 4),
        end: endOf(2027, 4, 30),
      ));
      // İçinde bulunulan ay ve önceki iki ay.
      expect(presets[ReportPreset.lastThreeMonths], (
        start: DateTime(2027, 3),
        end: endOf(2027, 5, 18),
      ));
      // Özel aralığın ön ayarı yoktur; kullanıcı seçer.
      expect(presets.containsKey(ReportPreset.custom), isFalse);
      expect(ReportPreset.values.map((p) => p.label).toList(), [
        'Bu ay',
        'Geçen ay',
        'Son 3 ay',
        'Özel aralık',
      ]);
    });

    test('AC-13.4 yıl sınırında "Geçen ay" ve "Son 3 ay" doğrudur', () {
      final january = ReportCalculations.dateRangePresets(DateTime(2027, 1, 2));

      expect(january[ReportPreset.lastMonth], (
        start: DateTime(2026, 12),
        end: endOf(2026, 12, 31),
      ));
      expect(january[ReportPreset.lastThreeMonths], (
        start: DateTime(2026, 11),
        end: endOf(2027, 1, 2),
      ));
      expect(january[ReportPreset.thisMonth], (
        start: DateTime(2027),
        end: endOf(2027, 1, 2),
      ));
      // Artık yılda Şubat 29 gün çeker.
      final march = ReportCalculations.dateRangePresets(DateTime(2028, 3, 10));
      expect(march[ReportPreset.lastMonth]!.end, endOf(2028, 2, 29));
    });

    test('AC-13.4 özel aralık: bitiş başlangıçtan önce ya da bugünden sonra '
        'olamaz; aralık en fazla 366 gündür', () {
      final now = DateTime(2027, 5, 18, 9);
      String? error(DateTime start, DateTime end) =>
          ReportCalculations.rangeError(start, end, now);

      expect(error(DateTime(2027, 5, 1), DateTime(2027, 5, 18)), isNull);
      // Başlangıç ve bitiş aynı gün olabilir.
      expect(error(DateTime(2027, 5, 18), DateTime(2027, 5, 18, 23)), isNull);
      expect(
        error(DateTime(2027, 5, 10), DateTime(2027, 5, 9)),
        'Bitiş, başlangıçtan sonra olmalıdır.',
      );
      expect(
        error(DateTime(2027, 5, 10), DateTime(2027, 5, 19)),
        'Bitiş, başlangıçtan sonra olmalıdır.',
      );
      // 366 gün kabul edilir, 367 gün edilmez.
      expect(error(DateTime(2026, 5, 18), DateTime(2027, 5, 18)), isNull);
      expect(
        error(DateTime(2026, 5, 17), DateTime(2027, 5, 18)),
        'En fazla bir yıllık aralık seçebilirsiniz.',
      );
    });

    test('AC-13.4 gün sayısı, günlük-aylık seçimi ve sorgu üst sınırı', () {
      final may = ReportCalculations.rangeOf(
        DateTime(2027, 5, 1, 15),
        DateTime(2027, 5, 31, 2),
      );
      expect(may, (start: DateTime(2027, 5), end: endOf(2027, 5, 31)));
      expect(ReportCalculations.dayCount(may), 31);
      expect(ReportCalculations.isDaily(may), isTrue);
      expect(ReportCalculations.endExclusive(may), DateTime(2027, 6));
      final longer = ReportCalculations.rangeOf(
        DateTime(2027, 5),
        DateTime(2027, 6),
      );
      expect(ReportCalculations.dayCount(longer), 32);
      expect(ReportCalculations.isDaily(longer), isFalse);
      expect(ReportCalculations.monthsOf(longer), [
        DateTime(2027, 5),
        DateTime(2027, 6),
      ]);
      // Yaz saati geçişi olan haftada da gün sayısı doğrudur.
      final spring = ReportCalculations.rangeOf(
        DateTime(2027, 3, 26),
        DateTime(2027, 3, 29),
      );
      expect(ReportCalculations.daysOf(spring), [
        DateTime(2027, 3, 26),
        DateTime(2027, 3, 27),
        DateTime(2027, 3, 28),
        DateTime(2027, 3, 29),
      ]);
    });
  });

  group('gelir', () {
    final range = ReportCalculations.rangeOf(
      DateTime(2027, 1, 1),
      DateTime(2027, 1, 4),
    );
    final payments = [
      payment(DateTime(2027, 1, 1, 9), 1500),
      payment(DateTime(2027, 1, 1, 18), 500, method: PaymentMethod.card),
      // İptal edilen ödeme hiçbir toplama katılmaz.
      payment(
        DateTime(2027, 1, 1, 12),
        9000,
        status: PaymentStatus.voided,
        method: PaymentMethod.card,
      ),
      payment(DateTime(2027, 1, 3, 23, 59), 250.5, method: PaymentMethod.card),
      // Aralığın dışındaki ödeme güne göre dağılıma girmez.
      payment(DateTime(2027, 1, 5), 700),
    ];

    test('AC-13.1 gelir toplamına iptal edilen ödemeler katılmaz', () {
      expect(ReportCalculations.totalRevenue(payments), 2950.5);
      expect(ReportCalculations.totalRevenue(const []), 0);
      expect(ReportCalculations.completed(payments), hasLength(4));
    });

    test(
      'AC-13.1 güne göre toplamlar doğrudur; ödeme olmayan gün sıfırdır',
      () {
        final byDay = ReportCalculations.revenueByDay(payments, range);

        expect(byDay.map((d) => d.date).toList(), [
          DateTime(2027, 1, 1),
          DateTime(2027, 1, 2),
          DateTime(2027, 1, 3),
          DateTime(2027, 1, 4),
        ]);
        expect(byDay.map((d) => d.amount).toList(), [2000, 0, 250.5, 0]);
      },
    );

    test('AC-13.1 aya göre toplamlar doğrudur; ödeme olmayan ay sıfırdır', () {
      final quarter = ReportCalculations.rangeOf(
        DateTime(2026, 11, 1),
        DateTime(2027, 1, 20),
      );
      final byMonth = ReportCalculations.revenueByMonth([
        payment(DateTime(2026, 11, 30, 23), 1000),
        payment(DateTime(2027, 1, 1), 300),
        payment(DateTime(2027, 1, 20, 22), 200),
        payment(DateTime(2027, 1, 10), 5000, status: PaymentStatus.voided),
        // Aralıktan sonraki ödeme katılmaz.
        payment(DateTime(2027, 1, 21), 999),
      ], quarter);

      expect(byMonth.map((m) => m.date).toList(), [
        DateTime(2026, 11),
        DateTime(2026, 12),
        DateTime(2027),
      ]);
      expect(byMonth.map((m) => m.amount).toList(), [1000, 0, 500]);
    });

    test('AC-13.1 ödeme yöntemine göre gelir: üç yöntem de yer alır', () {
      final byMethod = ReportCalculations.revenueByMethod(payments);

      expect(byMethod.keys.toList(), PaymentMethod.values);
      expect(byMethod[PaymentMethod.cash], 2200);
      expect(byMethod[PaymentMethod.card], 750.5);
      expect(byMethod[PaymentMethod.transfer], 0);
    });
  });

  test('AC-13.1 pakete göre satış: adet ve tutar; tutarı büyük olan üstte', () {
    final sales = ReportCalculations.salesByPackage([
      membership('u1'),
      membership('u2'),
      membership('u3', packageName: 'Yıllık', price: 12000),
      membership('u4', packageName: 'Haftalık', price: 500),
      membership('u5'),
    ]);

    expect(sales, [
      (packageName: 'Yıllık', count: 1, amount: 12000.0),
      (packageName: 'Aylık', count: 3, amount: 4500.0),
      (packageName: 'Haftalık', count: 1, amount: 500.0),
    ]);
    expect(ReportCalculations.salesByPackage(const []), isEmpty);
  });

  test('AC-13.2 visitsByDay kayıt olmayan günleri sıfır olarak içerir', () {
    final range = ReportCalculations.rangeOf(
      DateTime(2027, 1, 1),
      DateTime(2027, 1, 5),
    );
    final byDay = ReportCalculations.visitsByDay([
      visit(DateTime(2027, 1, 1, 7)),
      visit(DateTime(2027, 1, 1, 19), memberId: 'u2'),
      visit(DateTime(2027, 1, 4, 23, 59)),
      // Aralığın dışındaki girişler sayılmaz.
      visit(DateTime(2026, 12, 31, 23, 59)),
      visit(DateTime(2027, 1, 6)),
    ], range);

    expect(byDay.map((d) => d.count).toList(), [2, 0, 0, 1, 0]);
    expect(byDay.first.date, DateTime(2027, 1, 1));
    expect(byDay.last.date, DateTime(2027, 1, 5));
    // Hiç giriş yoksa bütün günler sıfırdır.
    expect(
      ReportCalculations.visitsByDay(const [], range).map((d) => d.count),
      everyElement(0),
    );
    // Aya göre sayım: kayıt olmayan ay sıfırdır.
    final months = ReportCalculations.countByMonth(
      [DateTime(2026, 11, 3), DateTime(2027, 1, 2), DateTime(2027, 1, 9)],
      ReportCalculations.rangeOf(DateTime(2026, 11, 1), DateTime(2027, 1, 31)),
    );
    expect(months.map((m) => m.count).toList(), [1, 0, 2]);
  });

  test('AC-13.3 appointmentsByTrainer durumlara göre doğru sayıları verir', () {
    final rows = ReportCalculations.appointmentsByTrainer([
      appointment('t1', 'Deniz Antrenör', AppointmentStatus.completed),
      appointment('t1', 'Deniz Antrenör', AppointmentStatus.completed),
      appointment('t1', 'Deniz Antrenör', AppointmentStatus.noShow),
      appointment('t1', 'Deniz Antrenör', AppointmentStatus.cancelled),
      // Bekleyen, onaylı ve reddedilen randevular tabloya girmez.
      appointment('t1', 'Deniz Antrenör', AppointmentStatus.pending),
      appointment('t1', 'Deniz Antrenör', AppointmentStatus.approved),
      appointment('t1', 'Deniz Antrenör', AppointmentStatus.rejected),
      appointment('t2', 'Ayşe Antrenör', AppointmentStatus.cancelled),
      appointment('t2', 'Ayşe Antrenör', AppointmentStatus.cancelled),
      // Yalnızca bekleyen randevusu olan antrenör tabloda yer almaz.
      appointment('t3', 'Can Antrenör', AppointmentStatus.pending),
    ]);

    expect(rows, [
      (trainerName: 'Ayşe Antrenör', completed: 0, noShow: 0, cancelled: 2),
      (trainerName: 'Deniz Antrenör', completed: 2, noShow: 1, cancelled: 1),
    ]);
    expect(
      ReportCalculations.completedAppointmentCount([
        appointment('t1', 'D', AppointmentStatus.completed),
        appointment('t2', 'A', AppointmentStatus.completed),
        appointment('t2', 'A', AppointmentStatus.noShow),
      ]),
      2,
    );
  });

  test('AC-13.5 activeMemberCount durumu active ama bitişi geçmiş üyeliği '
      'saymaz', () {
    final now = DateTime(2027, 1, 20, 10);
    final count = ReportCalculations.activeMemberCount([
      membership('gecerli'),
      // Durumu "active" ama bitişi dün: sayılmaz.
      membership('bitmis', end: DateTime(2027, 1, 19, 23, 59, 59, 999)),
      // Başlangıcı gelmemiş (ileri tarihli): sayılmaz.
      membership(
        'ileri',
        start: DateTime(2027, 2, 1),
        end: DateTime(2027, 3, 1),
      ),
      membership('donuk', status: MembershipStatus.frozen),
      membership('iptal', status: MembershipStatus.cancelled),
      membership('suresiDolmus', status: MembershipStatus.expired),
      // Aynı üyenin iki geçerli kaydı bir kez sayılır.
      membership('cift'),
      membership('cift', packageName: 'Yıllık'),
      // Bugün biten üyelik gün sonuna kadar geçerlidir.
      membership('bugun', end: DateTime(2027, 1, 20, 23, 59, 59, 999)),
    ], now);

    expect(count, 3);
    expect(ReportCalculations.activeMemberCount(const [], now), 0);
  });
}
