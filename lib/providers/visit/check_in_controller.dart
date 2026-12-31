// P-7.4 – Giriş-çıkış işlemleri
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/permissions.dart';
import '../../core/errors/app_failure.dart';
import '../../core/errors/failure_mapper.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/visit_utils.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/gym_visit.dart';
import '../../repositories/gym_visit_repository.dart';
import '../../repositories/membership_repository.dart';
import '../../repositories/user_repository.dart';
import '../user/user_providers.dart';

/// Hiç değer yaymayan akış; salon bilgisi gelene kadar "yükleniyor".
Stream<T> _pending<T>() => Stream<T>.multi((_) {});

(bool, String?) _watchGymId(Ref ref) => ref.watch(
  currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
);

/// İçeridekiler: salonda çıkışı yapılmamış kayıtlar; canlı dinlenir.
final openVisitsProvider = StreamProvider.autoDispose<List<GymVisit>>((ref) {
  final (isKnown, gymId) = _watchGymId(ref);
  if (!isKnown) return _pending();
  if (gymId == null) return Stream.value(const []);
  return ref.watch(gymVisitRepositoryProvider).watchOpenVisits(gymId);
});

/// Bugünün giriş-çıkış kayıtları, yeniden eskiye; canlı dinlenir.
final todayVisitsProvider = StreamProvider.autoDispose<List<GymVisit>>((ref) {
  final (isKnown, gymId) = _watchGymId(ref);
  if (!isKnown) return _pending();
  if (gymId == null) return Stream.value(const []);
  return ref
      .watch(gymVisitRepositoryProvider)
      .watchVisitsSince(
        gymId: gymId,
        from: MembershipUtils.startOfDay(DateTime.now()),
      );
});

/// S35 açıldığında bir kez çalışır: doluluk sayacı açık kayıt sayısından
/// farklıysa gerçek sayıya eşitlenir. Ekran sonucunu beklemez.
// BR-VIS-11
final occupancyReconcileProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  if (!ref.watch(permissionsProvider).contains(Permissions.visitManage)) {
    return;
  }
  final gymId = await ref.watch(
    currentUserProvider.selectAsync((user) => user?.gymId),
  );
  if (gymId == null) return;
  await ref.read(gymVisitRepositoryProvider).reconcileOccupancy(gymId);
});

/// Bir işlemin sonucunun türü.
enum VisitOutcomeKind { checkedIn, checkedOut, rejected }

/// Sonuç kartında gösterilen bilgi. Üyenin adı her işlemde gösterilir;
/// görevli, kodu gösteren kişinin o üye olduğunu buradan doğrular.
// BR-VIS-06
class VisitOutcome {
  const VisitOutcome({
    required this.kind,
    required this.title,
    this.memberName,
    this.details = const [],
  });

  final VisitOutcomeKind kind;

  /// "Giriş yapıldı", "Çıkış yapıldı" ya da ret nedeni.
  final String title;

  /// Üyenin adı; bilinmiyorsa (ör. geçersiz kod, başka salonun üyesi) null.
  final String? memberName;

  /// Girişte paket adı ve kalan gün; çıkışta kalış süresi.
  final List<String> details;
}

class CheckInState {
  const CheckInState({this.isBusy = false, this.outcome});

  /// Bir işlem sürüyor; yeni okuma ve dokunuşlar yok sayılır.
  final bool isBusy;

  /// Son işlemin sonucu; henüz işlem yapılmadıysa null.
  final VisitOutcome? outcome;
}

final checkInControllerProvider =
    NotifierProvider.autoDispose<CheckInController, CheckInState>(
      CheckInController.new,
    );

class CheckInController extends Notifier<CheckInState> {
  static const String checkedInTitle = 'Giriş yapıldı';
  static const String checkedOutTitle = 'Çıkış yapıldı';

  final ScanDebouncer _debouncer = ScanDebouncer();

  @override
  CheckInState build() {
    // İşlem anında oturumdaki kullanıcı hazır olsun diye kayıt dinlenir.
    ref.listen(currentUserProvider, (_, _) {});
    return const CheckInState();
  }

  /// Kameradan okunan metni işler. Aynı kod 5 saniye içinde yeniden okunursa
  /// yok sayılır.
  // BR-VIS-01, BR-VIS-07
  Future<void> processQr(String raw) async {
    if (state.isBusy || !_debouncer.shouldProcess(raw, DateTime.now())) return;
    final memberId = VisitUtils.parseQrContent(raw);
    if (memberId == null) {
      state = const CheckInState(
        outcome: VisitOutcome(
          kind: VisitOutcomeKind.rejected,
          title: VisitUtils.invalidQrMessage,
        ),
      );
      return;
    }
    await processMember(memberId, VisitMethod.qr);
  }

  /// Üye için giriş ya da çıkış yapar; QR ve elle işlem aynı kuralları
  /// uygular, yalnızca kayda yazılan yöntem farklıdır.
  // BR-VIS-08
  Future<void> processMember(String memberId, VisitMethod method) async {
    if (state.isBusy) return;
    state = CheckInState(isBusy: true, outcome: state.outcome);
    final outcome = await _process(memberId, method);
    if (ref.mounted) state = CheckInState(outcome: outcome);
  }

  /// "İçeridekiler" sekmesindeki "Çıkış yap".
  Future<void> checkOutVisit(GymVisit visit) async {
    if (state.isBusy) return;
    state = CheckInState(isBusy: true, outcome: state.outcome);
    VisitOutcome outcome;
    try {
      final closed = await ref
          .read(gymVisitRepositoryProvider)
          .checkOut(visit: visit, now: DateTime.now());
      outcome = _checkedOut(closed);
    } catch (error) {
      outcome = _rejected(visit.memberName, mapFailure(error).message);
    }
    if (ref.mounted) state = CheckInState(outcome: outcome);
  }

  Future<VisitOutcome> _process(String memberId, VisitMethod method) async {
    String? name;
    try {
      final actor = ref.read(currentUserProvider).value;
      final gymId = actor?.gymId;
      if (actor == null || gymId == null) {
        throw const AuthFailure(
          'Oturum bilgisi alınamadı. Yeniden giriş yapın.',
        );
      }
      final member = await _findMember(memberId, gymId);
      if (member == null) {
        // BR-VIS-02: başka salonun üyesinin adı gösterilmez.
        return _rejected(null, VisitUtils.notMemberMessage);
      }
      name = member.fullName;
      final memberships = await ref
          .read(membershipRepositoryProvider)
          .fetchMemberMemberships(gymId: gymId, memberId: memberId);
      final visits = ref.read(gymVisitRepositoryProvider);
      final openVisit = await visits.fetchOpenVisit(
        gymId: gymId,
        memberId: memberId,
      );
      final now = DateTime.now();
      final decision = VisitUtils.evaluateVisit(
        member: member,
        staffGymId: gymId,
        memberships: memberships,
        openVisit: openVisit,
        now: now,
      );
      switch (decision) {
        case VisitCheckIn(:final membership):
          await visits.checkIn(
            actor: actor,
            member: member,
            membership: membership,
            method: method,
            now: now,
          );
          return VisitOutcome(
            kind: VisitOutcomeKind.checkedIn,
            title: checkedInTitle,
            memberName: name,
            details: [
              membership.packageName,
              MembershipUtils.remainingLabel(membership, now),
            ],
          );
        case VisitCheckOut(:final visit):
          return _checkedOut(await visits.checkOut(visit: visit, now: now));
        case VisitRejected(:final reason):
          return _rejected(name, reason);
      }
    } catch (error) {
      return _rejected(name, mapFailure(error).message);
    }
  }

  /// Okutulan ya da seçilen kullanıcıyı bulur. Kayıt yoksa, başka bir salona
  /// bağlıysa ya da Security Rules okumaya izin vermiyorsa (başka salonun
  /// üyesi) null döner.
  Future<AppUser?> _findMember(String memberId, String gymId) async {
    try {
      final member = await ref.read(userRepositoryProvider).fetchUser(memberId);
      return member != null && member.gymId == gymId ? member : null;
    } on PermissionFailure {
      return null;
    }
  }

  VisitOutcome _checkedOut(GymVisit visit) {
    final checkOut = visit.checkOutAt ?? visit.checkInAt;
    return VisitOutcome(
      kind: VisitOutcomeKind.checkedOut,
      title: checkedOutTitle,
      memberName: visit.memberName,
      details: [
        'Kalış süresi: '
            '${VisitUtils.stayText(checkOut.difference(visit.checkInAt))}',
      ],
    );
  }

  VisitOutcome _rejected(String? name, String reason) {
    return VisitOutcome(
      kind: VisitOutcomeKind.rejected,
      title: reason,
      memberName: name,
    );
  }
}
