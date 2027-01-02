// P-13.4, P-14.1 – Salon ana sayfasının kart verileri
//
// Bu dosyadaki hiçbir provider üyelerin ölçüm, program ya da takviye verisini
// okumaz; salon ana sayfası yalnızca üyelik, ödeme, giriş ve üye kayıtlarını
// kullanır.
// BR-DSH-08
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/membership_utils.dart';
import '../../repositories/gym_visit_repository.dart';
import '../../repositories/payment_repository.dart';
import '../membership/members_providers.dart';
import '../user/user_providers.dart';
import 'report_calculations.dart';

/// Geçerli üyeliği olan üye sayısı; salonun canlı üyelik listesinden
/// hesaplanır.
// BR-DSH-04
final gymActiveMemberCountProvider = Provider.autoDispose<AsyncValue<int>>((
  ref,
) {
  return ref
      .watch(gymMembershipsProvider)
      .whenData(
        (items) => ReportCalculations.activeMemberCount(items, DateTime.now()),
      );
});

/// Bugünün giriş sayısı; toplama sorgusuyla okunur. Giriş ya da çıkış
/// yapıldığında salonun doluluğu değişir; sayım o zaman yeniden yapılır.
final gymTodayVisitCountProvider = FutureProvider.autoDispose<int>((ref) async {
  ref.watch(currentGymProvider.select((gym) => gym.value?.currentOccupancy));
  final gymId = await ref.watch(
    currentUserProvider.selectAsync((user) => user?.gymId),
  );
  if (gymId == null) return 0;
  // BR-DSH-05: "bugün" cihazın yerel saatine göre belirlenir.
  return ref
      .watch(gymVisitRepositoryProvider)
      .countVisitsSince(
        gymId: gymId,
        from: MembershipUtils.startOfDay(DateTime.now()),
      );
});

/// Bu ayın geliri: ayın ilk anından sonraki, iptal edilmemiş ödemelerin
/// toplamı; canlı dinlenir.
// BR-DSH-03
final gymMonthRevenueProvider = StreamProvider.autoDispose<double>((ref) {
  final (isKnown, gymId) = ref.watch(
    currentUserProvider.select((user) => (user.hasValue, user.value?.gymId)),
  );
  if (!isKnown) return Stream<double>.multi((_) {});
  if (gymId == null) return Stream.value(0);
  final now = DateTime.now();
  return ref
      .watch(paymentRepositoryProvider)
      .watchGymPaymentsSince(gymId: gymId, from: DateTime(now.year, now.month))
      .map(ReportCalculations.totalRevenue);
});

/// Üyelik bekleyenler: salona katılmış, hiç üyelik kaydı olmayan üyeler.
// BR-MBR-19
final membershipWaitersProvider =
    Provider.autoDispose<AsyncValue<List<MemberRow>>>((ref) {
      return ref
          .watch(memberRowsProvider(''))
          .whenData(
            (rows) => [
              for (final row in rows)
                if (row.status == MemberDisplayStatus.none &&
                    row.membership == null)
                  row,
            ],
          );
    });

/// Yakında bitecekler: geçerli üyeliğinin bitişine 7 gün ya da az kalan
/// üyeler; bitişi en yakın olan üstte.
// BR-MBR-18
final expiringSoonRowsProvider =
    Provider.autoDispose<AsyncValue<List<MemberRow>>>((ref) {
      return ref
          .watch(memberRowsProvider(''))
          .whenData(
            (rows) => MemberRows.filter(rows, MemberFilter.expiringSoon)
              ..sort(
                (a, b) =>
                    a.membership!.endDate.compareTo(b.membership!.endDate),
              ),
          );
    });
