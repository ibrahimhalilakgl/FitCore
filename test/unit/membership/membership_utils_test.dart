// P-6.1 – Üyelik hesaplarının testleri (AC-6.1 – AC-6.6)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/membership_utils.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/membership.dart';

Membership membership({
  required DateTime start,
  required DateTime end,
  MembershipStatus status = MembershipStatus.active,
  DateTime? freezeStart,
  int frozenDaysUsed = 0,
}) {
  return Membership(
    id: 'm1',
    gymId: 'g1',
    memberId: 'u1',
    memberName: 'Üye Bir',
    packageId: 'p1',
    packageName: 'Aylık',
    durationDays: 30,
    price: 1000,
    startDate: start,
    endDate: end,
    status: status,
    frozenDaysUsed: frozenDaysUsed,
    createdBy: 'sahip1',
    freezeStartDate: freezeStart,
  );
}

void main() {
  final jan1 = DateTime(2027, 1, 1);
  final jan30End = DateTime(2027, 1, 30, 23, 59, 59, 999);
  Membership january({
    MembershipStatus status = MembershipStatus.active,
    DateTime? freezeStart,
    int frozenDaysUsed = 0,
  }) => membership(
    start: jan1,
    end: jan30End,
    status: status,
    freezeStart: freezeStart,
    frozenDaysUsed: frozenDaysUsed,
  );

  test('AC-6.1 1 Ocak\'ta başlayan 30 günlük üyelik 30 Ocak\'ın son anında '
      'biter', () {
    expect(MembershipUtils.endDateFor(jan1, 30), jan30End);
    // Başlangıcın saati sonucu değiştirmez.
    expect(
      MembershipUtils.endDateFor(DateTime(2027, 1, 1, 15, 30), 30),
      jan30End,
    );
    // 1 günlük üyelik başladığı günün sonunda biter.
    expect(
      MembershipUtils.endDateFor(jan1, 1),
      DateTime(2027, 1, 1, 23, 59, 59, 999),
    );
    // Ay ve yıl sınırı: 15 Aralık + 30 gün → 13 Ocak.
    expect(
      MembershipUtils.endDateFor(DateTime(2026, 12, 15), 30),
      DateTime(2027, 1, 13, 23, 59, 59, 999),
    );
  });

  test('AC-6.2 kalan gün: etkin üyelikte tam güne yukarı yuvarlanır', () {
    expect(MembershipUtils.remainingDays(january(), jan1), 30);
    expect(
      MembershipUtils.remainingDays(january(), DateTime(2027, 1, 19, 10)),
      12,
    );
    expect(
      MembershipUtils.remainingLabel(january(), DateTime(2027, 1, 19, 10)),
      '12 gün kaldı',
    );
  });

  test('AC-6.2 kalan gün: bugün biten üyelikte 1\'dir ve "Bugün bitiyor" '
      'yazar', () {
    final lastDay = DateTime(2027, 1, 30, 10);

    expect(MembershipUtils.remainingDays(january(), lastDay), 1);
    expect(MembershipUtils.remainingLabel(january(), lastDay), 'Bugün bitiyor');
    expect(
      MembershipUtils.remainingDays(january(), DateTime(2027, 1, 29, 10)),
      2,
    );
    expect(
      MembershipUtils.remainingLabel(january(), DateTime(2027, 1, 29, 10)),
      '2 gün kaldı',
    );
  });

  test('AC-6.2 kalan gün: dondurulmuş üyelikte dondurma başlangıcındaki '
      'değerdir', () {
    final frozen = january(
      status: MembershipStatus.frozen,
      freezeStart: DateTime(2027, 1, 11, 9),
    );

    // 11 Ocak 09:00'da 20 gün kalmıştı; aradan ne kadar geçerse geçsin aynı.
    expect(MembershipUtils.remainingDays(frozen, DateTime(2027, 1, 11, 9)), 20);
    expect(MembershipUtils.remainingDays(frozen, DateTime(2027, 2, 20)), 20);
    expect(
      MembershipUtils.remainingLabel(frozen, DateTime(2027, 2, 20)),
      '20 gün kaldı',
    );
  });

  test('AC-6.2 kalan gün: süresi dolmuş üyelikte 0\'dır ve kaç gün önce '
      'bittiği yazar', () {
    final feb2 = DateTime(2027, 2, 2, 10);

    expect(MembershipUtils.remainingDays(january(), feb2), 0);
    expect(MembershipUtils.remainingLabel(january(), feb2), '3 gün önce bitti');
    final expired = january(status: MembershipStatus.expired);
    expect(MembershipUtils.remainingDays(expired, feb2), 0);
    expect(
      MembershipUtils.remainingLabel(expired, DateTime(2027, 1, 31, 0, 5)),
      '1 gün önce bitti',
    );
    expect(
      MembershipUtils.remainingDays(
        january(status: MembershipStatus.cancelled),
        jan1,
      ),
      0,
    );
  });

  test('AC-6.3 durumu active ama bitişi geçmiş üyelik geçerli sayılmaz', () {
    final afterEnd = DateTime(2027, 1, 31, 0, 0, 1);

    expect(MembershipUtils.isCurrentlyValid(january(), afterEnd), isFalse);
    expect(MembershipUtils.isExpired(january(), afterEnd), isTrue);
    expect(
      MembershipUtils.displayStatus([january()], afterEnd),
      MemberDisplayStatus.expired,
    );
  });

  test('AC-6.3 geçerlilik başlangıç ve bitiş anlarını kapsar; başlamamış ve '
      'dondurulmuş üyelik geçerli değildir', () {
    expect(MembershipUtils.isCurrentlyValid(january(), jan1), isTrue);
    expect(MembershipUtils.isCurrentlyValid(january(), jan30End), isTrue);
    expect(
      MembershipUtils.isCurrentlyValid(
        january(),
        DateTime(2026, 12, 31, 23, 59),
      ),
      isFalse,
    );
    expect(
      MembershipUtils.isUpcoming(january(), DateTime(2026, 12, 31, 23, 59)),
      isTrue,
    );
    for (final status in [
      MembershipStatus.frozen,
      MembershipStatus.expired,
      MembershipStatus.cancelled,
    ]) {
      expect(
        MembershipUtils.isCurrentlyValid(
          january(status: status),
          DateTime(2027, 1, 10),
        ),
        isFalse,
        reason: status.value,
      );
    }
  });

  test('AC-6.3 yakında bitecek: geçerli ve kalan gün 7 ya da az', () {
    expect(
      MembershipUtils.isExpiringSoon(january(), DateTime(2027, 1, 24, 10)),
      isTrue,
    );
    expect(
      MembershipUtils.isExpiringSoon(january(), DateTime(2027, 1, 23, 10)),
      isFalse,
    );
    expect(
      MembershipUtils.isExpiringSoon(january(), DateTime(2027, 1, 30, 23)),
      isTrue,
    );
    expect(
      MembershipUtils.isExpiringSoon(january(), DateTime(2027, 2, 1)),
      isFalse,
    );
  });

  test('AC-6.4 devam ettirmede bitiş dondurulan gün kadar ileri alınır', () {
    final frozen = january(
      status: MembershipStatus.frozen,
      freezeStart: DateTime(2027, 1, 11, 9),
    );

    final result = MembershipUtils.resumeResult(
      frozen,
      DateTime(2027, 1, 16, 18),
      30,
    );

    expect(result.addedDays, 5);
    expect(result.newEndDate, DateTime(2027, 2, 4, 23, 59, 59, 999));
    expect(result.newFrozenDaysUsed, 5);
  });

  test('AC-6.4 aynı gün devam ettirilirse en az 1 gün sayılır', () {
    final frozen = january(
      status: MembershipStatus.frozen,
      freezeStart: DateTime(2027, 1, 11, 9),
    );

    final result = MembershipUtils.resumeResult(
      frozen,
      DateTime(2027, 1, 11, 17),
      30,
    );

    expect(result.addedDays, 1);
    expect(result.newEndDate, DateTime(2027, 1, 31, 23, 59, 59, 999));
  });

  test('AC-6.4 dondurma hakkı aşılmaz', () {
    final frozen = january(
      status: MembershipStatus.frozen,
      freezeStart: DateTime(2027, 1, 11, 9),
      frozenDaysUsed: 20,
    );
    final later = DateTime(2027, 3, 1);

    expect(MembershipUtils.remainingFreezeDays(frozen, 30), 10);
    final result = MembershipUtils.resumeResult(frozen, later, 30);
    expect(result.addedDays, 10);
    expect(result.newEndDate, DateTime(2027, 2, 9, 23, 59, 59, 999));
    expect(result.newFrozenDaysUsed, 30);
    expect(MembershipUtils.isFreezeExhausted(frozen, later, 30), isTrue);
    expect(
      MembershipUtils.isFreezeExhausted(frozen, DateTime(2027, 1, 20), 30),
      isFalse,
    );
    expect(
      MembershipUtils.isFreezeExhausted(frozen, DateTime(2027, 1, 21), 30),
      isTrue,
    );
    // Hakkın tamamı kullanılmışsa kalan hak sıfırdır, eksiye düşmez.
    expect(
      MembershipUtils.remainingFreezeDays(january(frozenDaysUsed: 45), 30),
      0,
    );
  });

  test(
    'AC-6.5 çakışan tarih aralığı reddedilir, bitişik aralık kabul edilir',
    () {
      final existing = [january()];
      DateTime end(DateTime start) => MembershipUtils.endDateFor(start, 30);

      // Mevcut üyeliğin içinde başlayan
      expect(
        MembershipUtils.overlaps(
          DateTime(2027, 1, 15),
          end(DateTime(2027, 1, 15)),
          existing,
        ),
        isTrue,
      );
      // Mevcut üyeliğin son gününde başlayan
      expect(
        MembershipUtils.overlaps(
          DateTime(2027, 1, 30),
          end(DateTime(2027, 1, 30)),
          existing,
        ),
        isTrue,
      );
      // Önce başlayıp mevcut üyeliğin içine taşan
      expect(
        MembershipUtils.overlaps(
          DateTime(2026, 12, 20),
          end(DateTime(2026, 12, 20)),
          existing,
        ),
        isTrue,
      );
      // Bitişik: ertesi gün başlayan
      expect(
        MembershipUtils.overlaps(
          DateTime(2027, 1, 31),
          end(DateTime(2027, 1, 31)),
          existing,
        ),
        isFalse,
      );
      // Bitişik: mevcut üyelikten bir gün önce biten
      expect(
        MembershipUtils.overlaps(
          DateTime(2026, 12, 2),
          end(DateTime(2026, 12, 2)),
          existing,
        ),
        isFalse,
      );
    },
  );

  test('AC-6.5 çakışmada yalnızca active ve frozen üyelikler sayılır', () {
    final start = DateTime(2027, 1, 15);
    final end = MembershipUtils.endDateFor(start, 30);

    expect(
      MembershipUtils.overlaps(start, end, [
        january(status: MembershipStatus.frozen),
      ]),
      isTrue,
    );
    expect(
      MembershipUtils.overlaps(start, end, [
        january(status: MembershipStatus.expired),
      ]),
      isFalse,
    );
    expect(
      MembershipUtils.overlaps(start, end, [
        january(status: MembershipStatus.cancelled),
      ]),
      isFalse,
    );
    expect(MembershipUtils.overlaps(start, end, const []), isFalse);
  });

  test('AC-6.6 yenileme başlangıcı mevcut bitişi izleyen gündür', () {
    expect(
      MembershipUtils.renewalStartDate(january(), DateTime(2027, 1, 20, 14)),
      DateTime(2027, 1, 31),
    );
  });

  test('AC-6.6 mevcut üyelik bitmişse ya da yoksa yenileme bugün başlar', () {
    final now = DateTime(2027, 2, 10, 14, 30);

    expect(
      MembershipUtils.renewalStartDate(january(), now),
      DateTime(2027, 2, 10),
    );
    expect(MembershipUtils.renewalStartDate(null, now), DateTime(2027, 2, 10));
  });

  test('AC-6.3 durum etiketi: etkin, yakında bitecek, dondurulmuş, süresi '
      'dolmuş, üyeliği yok', () {
    final frozen = january(
      status: MembershipStatus.frozen,
      freezeStart: DateTime(2027, 1, 11),
    );
    final future = membership(
      start: DateTime(2027, 2, 5),
      end: MembershipUtils.endDateFor(DateTime(2027, 2, 5), 30),
    );

    expect(
      MembershipUtils.displayStatus([january()], DateTime(2027, 1, 10)),
      MemberDisplayStatus.active,
    );
    expect(
      MembershipUtils.displayStatus([january()], DateTime(2027, 1, 28)),
      MemberDisplayStatus.expiringSoon,
    );
    expect(
      MembershipUtils.displayStatus([frozen], DateTime(2027, 1, 28)),
      MemberDisplayStatus.frozen,
    );
    expect(
      MembershipUtils.displayStatus([
        january(status: MembershipStatus.expired),
      ], DateTime(2027, 2, 3)),
      MemberDisplayStatus.expired,
    );
    expect(
      MembershipUtils.displayStatus(const [], DateTime(2027, 1, 10)),
      MemberDisplayStatus.none,
    );
    expect(
      MembershipUtils.displayStatus([
        january(status: MembershipStatus.cancelled),
      ], DateTime(2027, 1, 10)),
      MemberDisplayStatus.none,
    );
    // Yalnızca ileri tarihli üyeliği olan "Etkin" sayılır.
    expect(
      MembershipUtils.displayStatus([future], DateTime(2027, 1, 20)),
      MemberDisplayStatus.active,
    );
    // Eski üyeliği bitmiş, yenisi geçerli olan üye "Etkin"dir.
    expect(
      MembershipUtils.displayStatus([
        january(status: MembershipStatus.expired),
        future,
      ], DateTime(2027, 2, 6)),
      MemberDisplayStatus.active,
    );
    expect(
      MembershipUtils.currentMembership([
        january(),
        future,
      ], DateTime(2027, 1, 20)),
      isNotNull,
    );
    expect(
      MembershipUtils.currentMembership([future], DateTime(2027, 1, 20)),
      same(future),
    );
    expect(
      MembershipUtils.currentMembership(const [], DateTime(2027, 1, 20)),
      isNull,
    );
  });
}
