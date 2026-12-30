// P-6.1 – P-6.5 – Üyelik hesapları ve doğrulayıcıları: arayüzden ve Firebase'den
// bağımsız saf işlevler
import 'dart:math' as math;

import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/membership.dart';
import '../constants/app_strings.dart';
import 'formatters.dart';
import 'validators.dart';

/// Üyeler listesinde ve üyelik kartında gösterilen durum
/// (modules/membership.md, Bölüm 5, "Durum etiketi").
enum MemberDisplayStatus {
  active('Etkin'),
  expiringSoon('Yakında bitecek'),
  frozen('Dondurulmuş'),
  expired('Süresi dolmuş'),
  none('Üyeliği yok');

  const MemberDisplayStatus(this.label);

  final String label;
}

/// Dondurulmuş üyeliği devam ettirmenin sonucu.
typedef ResumeResult = ({
  int addedDays,
  DateTime newEndDate,
  int newFrozenDaysUsed,
});

/// Üyelik hesapları. Her işlev "şimdi" değerini parametre olarak alır; böylece
/// testte istenen an verilebilir ve sonuç saate bağlı kalmaz.
abstract final class MembershipUtils {
  /// "Yakında bitecek" sayılan gün sınırı.
  // BR-MBR-18
  static const int expiringSoonDays = 7;

  /// Yeni üyeliğin başlangıcı bugünden en fazla bu kadar gün sonra olabilir.
  // BR-MBR-04
  static const int maxStartOffsetDays = 30;

  /// Aynı üyeliğe iki hatırlatma arasında geçmesi gereken süre.
  // BR-MBR-17
  static const Duration reminderInterval = Duration(hours: 24);

  /// Günün ilk anı (00:00).
  static DateTime startOfDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Günün son anı (23:59:59.999).
  static DateTime endOfDay(DateTime value) =>
      DateTime(value.year, value.month, value.day, 23, 59, 59, 999);

  /// İki tarih arasındaki takvim günü farkı; saatler dikkate alınmaz.
  static int calendarDaysBetween(DateTime from, DateTime to) {
    return DateTime.utc(
      to.year,
      to.month,
      to.day,
    ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
  }

  /// Bitiş tarihi = başlangıç + süre − 1 gün; bitiş gününün son anıdır.
  // BR-MBR-03
  static DateTime endDateFor(DateTime startDate, int durationDays) {
    return endOfDay(
      DateTime(
        startDate.year,
        startDate.month,
        startDate.day + durationDays - 1,
      ),
    );
  }

  /// Geçerli üyelik: durumu `active` ve şimdi, başlangıç ile bitiş arasında.
  /// Yalnızca `status` alanına bakılmaz (FR-MBR-13).
  // BR-MBR-07
  static bool isCurrentlyValid(Membership membership, DateTime now) {
    return membership.status == MembershipStatus.active &&
        !now.isBefore(membership.startDate) &&
        !now.isAfter(membership.endDate);
  }

  /// İleri tarihli üyelik: durumu `active`, başlangıcı henüz gelmemiş.
  static bool isUpcoming(Membership membership, DateTime now) {
    return membership.status == MembershipStatus.active &&
        now.isBefore(membership.startDate);
  }

  /// Süresi dolmuş: durumu `expired` ya da durumu hâlâ `active` olduğu hâlde
  /// bitişi geçmiş.
  static bool isExpired(Membership membership, DateTime now) {
    return membership.status == MembershipStatus.expired ||
        (membership.status == MembershipStatus.active &&
            now.isAfter(membership.endDate));
  }

  /// Kalan gün: bitiş ile şimdi arasındaki süre, tam güne yukarı yuvarlanır;
  /// bitiş günü içinde 1, bitiş geçtiyse 0'dır. Dondurulmuş üyelikte dondurma
  /// başlangıcındaki değerdir. Süresi dolmuş ve iptal edilmiş üyelikte 0'dır.
  // BR-MBR-08
  static int remainingDays(Membership membership, DateTime now) {
    final DateTime from;
    switch (membership.status) {
      case MembershipStatus.expired || MembershipStatus.cancelled:
        return 0;
      case MembershipStatus.frozen:
        from = membership.freezeStartDate ?? now;
      case MembershipStatus.active:
        from = now;
    }
    final milliseconds = membership.endDate.difference(from).inMilliseconds;
    if (milliseconds <= 0) return 0;
    return (milliseconds / Duration.millisecondsPerDay).ceil();
  }

  /// Kalan sürenin metni: "12 gün kaldı", "Bugün bitiyor", "3 gün önce bitti".
  // BR-MBR-08
  static String remainingLabel(Membership membership, DateTime now) {
    if (isExpired(membership, now)) {
      final since = calendarDaysBetween(membership.endDate, now);
      return Formatters.remainingDays(-math.max(1, since));
    }
    if (isCurrentlyValid(membership, now) &&
        calendarDaysBetween(now, membership.endDate) == 0) {
      return Formatters.remainingDays(0);
    }
    return Formatters.remainingDays(remainingDays(membership, now));
  }

  /// Yakında bitecek: geçerli ve kalan gün 7 ya da az.
  // BR-MBR-18
  static bool isExpiringSoon(Membership membership, DateTime now) {
    return isCurrentlyValid(membership, now) &&
        remainingDays(membership, now) <= expiringSoonDays;
  }

  /// Yenilemede yeni üyeliğin başlangıcı: mevcut bitişi izleyen gün; mevcut
  /// üyelik yoksa ya da bitmişse bugün.
  // BR-MBR-06
  static DateTime renewalStartDate(Membership? current, DateTime now) {
    if (current == null || current.endDate.isBefore(now)) {
      return startOfDay(now);
    }
    final end = current.endDate;
    return DateTime(end.year, end.month, end.day + 1);
  }

  // P-6.4
  /// Yenilemenin esas alacağı üyelik: bitişi henüz geçmemiş `active`
  /// üyeliklerden bitişi en geç olan; yoksa null. Böylece ileri tarihli bir
  /// üyeliği olan üye yeniden yenilenirse yeni üyelik en sona eklenir.
  // BR-MBR-06
  static Membership? renewalBase(
    Iterable<Membership> memberships,
    DateTime now,
  ) {
    Membership? base;
    for (final membership in memberships) {
      if (membership.status == MembershipStatus.active &&
          !membership.endDate.isBefore(now) &&
          (base == null || membership.endDate.isAfter(base.endDate))) {
        base = membership;
      }
    }
    return base;
  }

  /// Yeni üyeliğin başlangıcı geçerli mi: bugün ya da en fazla 30 gün sonrası.
  // BR-MBR-04
  static bool isAllowedStartDate(DateTime startDate, DateTime now) {
    final offset = calendarDaysBetween(now, startDate);
    return offset >= 0 && offset <= maxStartOffsetDays;
  }

  /// [start]–[end] aralığı, üyenin `active` ya da `frozen` üyeliklerinden
  /// biriyle çakışıyor mu. Bitişik aralıklar (biri bittiği günün ertesi günü
  /// diğeri başlıyor) çakışma sayılmaz.
  // BR-MBR-05
  static bool overlaps(
    DateTime start,
    DateTime end,
    Iterable<Membership> existingMemberships,
  ) {
    return existingMemberships.any(
      (membership) =>
          (membership.status == MembershipStatus.active ||
              membership.status == MembershipStatus.frozen) &&
          !start.isAfter(membership.endDate) &&
          !membership.startDate.isAfter(end),
    );
  }

  /// Kalan dondurma hakkı = salonun dondurma hakkı − kullanılan gün.
  // BR-MBR-09
  static int remainingFreezeDays(Membership membership, int freezeMaxDays) {
    return math.max(0, freezeMaxDays - membership.frozenDaysUsed);
  }

  /// Devam ettirmenin sonucu: eklenecek gün = dondurma başlangıcından bugüne
  /// geçen gün (en az 1), kalan dondurma hakkıyla sınırlı; bitiş bu kadar gün
  /// ileri alınır, kullanılan dondurma günü aynı kadar artar.
  // BR-MBR-10
  static ResumeResult resumeResult(
    Membership membership,
    DateTime now,
    int freezeMaxDays,
  ) {
    final frozenAt = membership.freezeStartDate ?? now;
    final elapsed = math.max(1, calendarDaysBetween(frozenAt, now));
    final added = math.min(
      elapsed,
      remainingFreezeDays(membership, freezeMaxDays),
    );
    final end = membership.endDate;
    return (
      addedDays: added,
      newEndDate: DateTime(
        end.year,
        end.month,
        end.day + added,
        end.hour,
        end.minute,
        end.second,
        end.millisecond,
      ),
      newFrozenDaysUsed: membership.frozenDaysUsed + added,
    );
  }

  /// Dondurma hakkı dolmuş mu: dondurulmuş üyelikte geçen gün, kalan dondurma
  /// hakkına ulaşmış ya da onu aşmış.
  // BR-MBR-11
  static bool isFreezeExhausted(
    Membership membership,
    DateTime now,
    int freezeMaxDays,
  ) {
    final frozenAt = membership.freezeStartDate;
    if (membership.status != MembershipStatus.frozen || frozenAt == null) {
      return false;
    }
    return calendarDaysBetween(frozenAt, now) >=
        remainingFreezeDays(membership, freezeMaxDays);
  }

  /// Üyenin durumunu belirleyen üyelik: geçerli olan; yoksa dondurulmuş olan;
  /// yoksa en yakın ileri tarihli olan; hiçbiri yoksa null.
  static Membership? currentMembership(
    Iterable<Membership> memberships,
    DateTime now,
  ) {
    Membership? frozen;
    Membership? upcoming;
    for (final membership in memberships) {
      if (isCurrentlyValid(membership, now)) return membership;
      if (membership.status == MembershipStatus.frozen) {
        frozen ??= membership;
      } else if (isUpcoming(membership, now) &&
          (upcoming == null ||
              membership.startDate.isBefore(upcoming.startDate))) {
        upcoming = membership;
      }
    }
    return frozen ?? upcoming;
  }

  /// Süresi dolmuş üyeliklerin en son biteni; yoksa null.
  static Membership? latestExpired(
    Iterable<Membership> memberships,
    DateTime now,
  ) {
    Membership? latest;
    for (final membership in memberships) {
      if (isExpired(membership, now) &&
          (latest == null || membership.endDate.isAfter(latest.endDate))) {
        latest = membership;
      }
    }
    return latest;
  }

  /// Üyenin listede ve kartta gösterilen durumu.
  static MemberDisplayStatus displayStatus(
    Iterable<Membership> memberships,
    DateTime now,
  ) {
    final current = currentMembership(memberships, now);
    if (current != null) {
      if (current.status == MembershipStatus.frozen) {
        return MemberDisplayStatus.frozen;
      }
      return isExpiringSoon(current, now)
          ? MemberDisplayStatus.expiringSoon
          : MemberDisplayStatus.active;
    }
    return latestExpired(memberships, now) != null
        ? MemberDisplayStatus.expired
        : MemberDisplayStatus.none;
  }
}

// P-6.2
/// Paket, üyelik ve ödeme formlarının alan doğrulayıcıları
/// (docs/modules/membership.md, Bölüm 6).
abstract final class MembershipValidators {
  static const String packageNameMessage =
      'Paket adı 2 ile 40 karakter arasında olmalıdır.';
  static const String priceMessage = 'Geçerli bir fiyat girin.';

  static String? packageName(String? value) {
    final length = value?.trim().length ?? 0;
    return length < 2 || length > 40 ? packageNameMessage : null;
  }

  static String? packageDescription(String? value) =>
      Validators.maxLength(value, 200);

  /// Süre: 1–730 gün, tam sayı.
  static String? durationDays(String? value) {
    final error = Validators.numberRange(value, 1, 730);
    if (error != null) return error;
    return int.tryParse(value!.trim()) == null
        ? AppStrings.validationNumberRange('1', '730')
        : null;
  }

  // P-6.4
  static const String startDateMessage =
      'Başlangıç tarihi bugün ya da en fazla 30 gün sonrası olabilir.';
  static const String paymentAmountMessage = 'Tutar sıfırdan büyük olmalıdır.';

  /// Ödeme tutarı: zorunlu ve sıfırdan büyük.
  // BR-MBR-15
  static String? paymentAmount(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return AppStrings.validationRequired;
    final number = Validators.parseDecimal(text);
    return number == null || number <= 0 ? paymentAmountMessage : null;
  }

  static String? note(String? value) => Validators.maxLength(value, 200);

  // P-6.5
  static const String cancelReasonMessage =
      'İptal nedeni en az 5 karakter olmalıdır.';

  /// Üyelik ve ödeme iptalinin nedeni: zorunlu, 5–200 karakter.
  // BR-MBR-12
  static String? cancelReason(String? value) =>
      Validators.minLength(value, 5, cancelReasonMessage) ??
      Validators.maxLength(value, 200);

  /// Fiyat: 0–1.000.000; ücretsiz paket için 0 girilebilir.
  static String? price(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return AppStrings.validationRequired;
    final number = Validators.parseDecimal(text);
    return number == null || number < 0 || number > 1000000
        ? priceMessage
        : null;
  }
}

// P-6.3
/// S32 Üyeler ekranındaki süzgeçler.
enum MemberFilter {
  all('Tümü'),
  active('Etkin'),
  expiringSoon('Yakında bitecek'),
  frozen('Dondurulmuş'),
  expired('Süresi dolmuş'),
  none('Üyeliği yok');

  const MemberFilter(this.label);

  final String label;

  /// Bu süzgeç verilen durumdaki üyeyi gösterir mi. "Etkin" süzgeci yakında
  /// bitecek üyelikleri de kapsar; onlar da geçerli üyeliktir.
  bool matches(MemberDisplayStatus status) {
    return switch (this) {
      MemberFilter.all => true,
      MemberFilter.active =>
        status == MemberDisplayStatus.active ||
            status == MemberDisplayStatus.expiringSoon,
      MemberFilter.expiringSoon => status == MemberDisplayStatus.expiringSoon,
      MemberFilter.frozen => status == MemberDisplayStatus.frozen,
      MemberFilter.expired => status == MemberDisplayStatus.expired,
      MemberFilter.none => status == MemberDisplayStatus.none,
    };
  }
}

/// Üyeler listesinin bir satırı: üye, durumu ve durumu belirleyen üyelik
/// (geçerli, dondurulmuş, ileri tarihli ya da en son biten).
typedef MemberRow = ({
  AppUser user,
  MemberDisplayStatus status,
  Membership? membership,
});

/// Üyeler listesinin saf hesapları.
abstract final class MemberRows {
  /// Üyeleri, salonun üyelik kayıtlarıyla eşleştirip durumlarını belirler.
  /// Üyelerin sırası korunur.
  static List<MemberRow> build(
    Iterable<AppUser> users,
    Iterable<Membership> memberships,
    DateTime now,
  ) {
    final byMember = <String, List<Membership>>{};
    for (final membership in memberships) {
      byMember.putIfAbsent(membership.memberId, () => []).add(membership);
    }
    return [
      for (final user in users)
        () {
          final own = byMember[user.id] ?? const <Membership>[];
          return (
            user: user,
            status: MembershipUtils.displayStatus(own, now),
            membership:
                MembershipUtils.currentMembership(own, now) ??
                MembershipUtils.latestExpired(own, now),
          );
        }(),
    ];
  }

  static List<MemberRow> filter(List<MemberRow> rows, MemberFilter filter) {
    return [
      for (final row in rows)
        if (filter.matches(row.status)) row,
    ];
  }

  /// Satırın alt metni: paket adı ve üyeliğin süresiyle ilgili bilgi.
  static String? subtitle(
    MemberRow row,
    DateTime now,
    String Function(DateTime) formatDate,
  ) {
    final membership = row.membership;
    if (membership == null) return null;
    final name = membership.packageName;
    if (MembershipUtils.isUpcoming(membership, now)) {
      return '$name • ${formatDate(membership.startDate)} tarihinde başlıyor';
    }
    return '$name • ${MembershipUtils.remainingLabel(membership, now)}';
  }
}
