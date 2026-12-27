// P-1.3 – Para, tarih ve süre biçimlerinin testi (AC-1.10)
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yenifit/core/utils/date_utils.dart';
import 'package:yenifit/core/utils/formatters.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting(AppDateUtils.locale);
  });

  test('AC-1.10 1500 değeri "1.500,00 ₺" olarak biçimlenir', () {
    expect(Formatters.money(1500), '1.500,00 ₺');
    expect(Formatters.money(0), '0,00 ₺');
    expect(Formatters.money(1234567.5), '1.234.567,50 ₺');
  });

  test('AC-1.10 9 Aralık 2026 uzun ve kısa tarih olarak biçimlenir', () {
    final value = DateTime(2026, 12, 9, 14, 30);
    expect(AppDateUtils.date(value), '9 Aralık 2026');
    expect(AppDateUtils.shortDate(value), '09.12.2026');
  });

  test(
    'AC-1.10 saat 24 saat biçiminde, tarih-saat gün ay saat biçimindedir',
    () {
      final value = DateTime(2026, 12, 9, 14, 30);
      expect(AppDateUtils.time(value), '14:30');
      expect(AppDateUtils.time(DateTime(2026, 12, 9, 7, 5)), '07:05');
      expect(AppDateUtils.dateTime(value), '9 Aralık 14:30');
    },
  );

  test('AC-1.10 kalan süre ve doluluk dokümandaki örneklerle aynıdır', () {
    expect(Formatters.remainingDays(12), '12 gün kaldı');
    expect(Formatters.remainingDays(0), 'Bugün bitiyor');
    expect(Formatters.remainingDays(-3), '3 gün önce bitti');
    expect(Formatters.occupancy(34, 100), '34 / 100');
  });

  test('AC-1.10 göreli zaman dakika, saat, dün ve tarih olarak yazılır', () {
    final now = DateTime(2026, 12, 9, 14, 30);
    String relative(DateTime value) => AppDateUtils.relative(value, now: now);

    expect(relative(DateTime(2026, 12, 9, 14, 29, 40)), 'Az önce');
    expect(relative(DateTime(2026, 12, 9, 14, 25)), '5 dk önce');
    expect(relative(DateTime(2026, 12, 9, 11, 30)), '3 sa önce');
    expect(relative(DateTime(2026, 12, 8, 23, 0)), 'Dün');
    expect(relative(DateTime(2026, 12, 3, 10, 0)), '3 Aralık');
    expect(relative(DateTime(2025, 12, 3, 10, 0)), '3 Aralık 2025');
  });
}
