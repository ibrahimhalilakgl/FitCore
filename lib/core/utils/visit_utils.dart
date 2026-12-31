// P-7.1, P-7.4 – Giriş-çıkış: QR içeriği, giriş değerlendirmesi ve doluluk etiketi
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/gym_visit.dart';
import '../../models/membership.dart';
import 'membership_utils.dart';

/// Bir QR okutma ya da elle işlemin sonucu: giriş, çıkış ya da ret.
sealed class VisitDecision {
  const VisitDecision();
}

/// Üye geçerli üyeliğiyle giriş yapabilir.
final class VisitCheckIn extends VisitDecision {
  const VisitCheckIn(this.membership);

  /// Girişte geçerli sayılan üyelik.
  final Membership membership;
}

/// Üye içeride; işlem çıkıştır.
final class VisitCheckOut extends VisitDecision {
  const VisitCheckOut(this.visit);

  /// Kapatılacak açık kayıt.
  final GymVisit visit;
}

/// İşlem yapılmaz; [reason] görevliye gösterilir.
final class VisitRejected extends VisitDecision {
  const VisitRejected(this.reason);

  final String reason;
}

/// Salonun doluluk düzeyi.
// BR-VIS-12
enum OccupancyLevel {
  calm('Sakin'),
  normal('Normal'),
  busy('Yoğun');

  const OccupancyLevel(this.label);

  final String label;
}

/// Giriş-çıkışın saf işlevleri: arayüze ve Firebase'e bağlı değildir.
abstract final class VisitUtils {
  /// QR içeriğinin öneki. Kod kişisel bilgi taşımaz; yalnızca kullanıcı
  /// kimliğini içerir.
  static const String qrPrefix = 'yenifit:member:';

  static const String invalidQrMessage = 'Geçersiz QR kod.';
  static const String notMemberMessage =
      'Bu kullanıcı salonunuzun üyesi değil.';
  static const String noMembershipReason = 'Üyeliği yok';
  static const String expiredReason = 'Üyeliğinin süresi dolmuş';
  static const String frozenReason = 'Üyeliği dondurulmuş';
  static const String notStartedReason = 'Üyeliği henüz başlamamış';

  static final RegExp _qrPattern = RegExp(
    r'^yenifit:member:([A-Za-z0-9_-]{1,128})$',
  );

  /// Üyenin QR kodunun içeriği: "yenifit:member:{uid}".
  // BR-VIS-01
  static String buildQrContent(String uid) => '$qrPrefix$uid';

  /// Okunan metinden kullanıcı kimliğini çıkarır; metin beklenen biçimde
  /// değilse null döner.
  // BR-VIS-01
  static String? parseQrContent(String? text) {
    if (text == null) return null;
    return _qrPattern.firstMatch(text.trim())?.group(1);
  }

  /// Okutulan ya da seçilen üye için yapılacak işlemi belirler.
  ///
  /// [staffGymId] işlemi yapan görevlinin salonu, [memberships] üyenin o
  /// salondaki üyelikleri, [openVisit] üyenin çıkışı yapılmamış kaydıdır
  /// (yoksa null).
  static VisitDecision evaluateVisit({
    required AppUser member,
    required String staffGymId,
    required Iterable<Membership> memberships,
    required GymVisit? openVisit,
    required DateTime now,
  }) {
    // BR-VIS-02
    if (member.gymId != staffGymId) {
      return const VisitRejected(notMemberMessage);
    }
    // BR-VIS-03: açık kaydı varsa işlem çıkıştır; çıkışta üyelik aranmaz.
    if (openVisit != null) return VisitCheckOut(openVisit);
    // BR-VIS-04: girişte geçerli üyelik aranır (BR-MBR-07).
    for (final membership in memberships) {
      if (MembershipUtils.isCurrentlyValid(membership, now)) {
        return VisitCheckIn(membership);
      }
    }
    return VisitRejected(rejectionReason(memberships, now));
  }

  /// Geçerli üyeliği olmayan üyenin neden reddedildiği.
  // BR-VIS-04
  static String rejectionReason(
    Iterable<Membership> memberships,
    DateTime now,
  ) {
    final current = MembershipUtils.currentMembership(memberships, now);
    if (current != null) {
      return current.status == MembershipStatus.frozen
          ? frozenReason
          : notStartedReason;
    }
    return MembershipUtils.latestExpired(memberships, now) != null
        ? expiredReason
        : noMembershipReason;
  }

  /// Doluluk düzeyi: oran %60'ın altındaysa sakin, %60–85 arasıysa normal,
  /// %85'in üstündeyse yoğun. Kesirli sayı hatası olmasın diye tam sayılarla
  /// karşılaştırılır.
  // BR-VIS-12
  static OccupancyLevel occupancyLevel(int current, int capacity) {
    if (capacity <= 0) {
      return current > 0 ? OccupancyLevel.busy : OccupancyLevel.calm;
    }
    if (current * 100 < capacity * 60) return OccupancyLevel.calm;
    if (current * 100 <= capacity * 85) return OccupancyLevel.normal;
    return OccupancyLevel.busy;
  }

  /// Kalış süresinin metni: "1 sa 25 dk", "45 dk" (docs/05, Bölüm 10).
  static String stayText(Duration stay) {
    final minutes = stay.isNegative ? 0 : stay.inMinutes;
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return hours == 0 ? '$rest dk' : '$hours sa $rest dk';
  }
}

// P-7.4
/// Aynı QR kodun kısa süre içinde yeniden okunmasını ayıklar. Kamera, kodu
/// kadrajda kaldığı sürece saniyede birçok kez okur; ikinci okuma işlenirse
/// giriş yapan üye hemen çıkış yapmış olurdu.
// BR-VIS-07
class ScanDebouncer {
  ScanDebouncer({this.window = const Duration(seconds: 5)});

  /// Aynı kodun yok sayılacağı süre.
  final Duration window;

  String? _lastCode;
  DateTime? _lastAt;

  /// [code] şimdi işlenmeli mi. Aynı kod [window] içinde yeniden gelirse false
  /// döner; farklı kod her zaman işlenir.
  bool shouldProcess(String code, DateTime now) {
    final lastAt = _lastAt;
    if (_lastCode == code &&
        lastAt != null &&
        now.difference(lastAt) < window) {
      return false;
    }
    _lastCode = code;
    _lastAt = now;
    return true;
  }
}
