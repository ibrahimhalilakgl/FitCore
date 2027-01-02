// P-13.5 – Yönetici ana sayfasının kart verileri
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/enums.dart';
import '../../models/gym_application.dart';
import '../../repositories/gym_application_repository.dart';
import '../../repositories/gym_repository.dart';
import '../../repositories/user_repository.dart';

/// En yeni beş başvuru; canlı dinlenir.
final latestApplicationsProvider =
    StreamProvider.autoDispose<List<GymApplication>>(
      (ref) => ref.watch(gymApplicationRepositoryProvider).watchLatest(),
    );

/// Bekleyen başvuru sayısı; toplama sorgusuyla okunur. Son başvurular
/// değiştiğinde (yeni başvuru, onay, ret) yeniden sayılır.
final pendingApplicationCountProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(
    latestApplicationsProvider.select(
      (value) => value.value
          ?.map((item) => '${item.id}:${item.status.value}')
          .join(','),
    ),
  );
  return ref.watch(gymApplicationRepositoryProvider).countPending();
});

/// Etkin ve askıdaki salon sayıları.
typedef GymCounts = ({int active, int suspended});

final gymCountsProvider = FutureProvider.autoDispose<GymCounts>((ref) async {
  final repository = ref.watch(gymRepositoryProvider);
  final counts = await Future.wait([
    repository.countByStatus(GymStatus.active),
    repository.countByStatus(GymStatus.suspended),
  ]);
  return (active: counts[0], suspended: counts[1]);
});

/// Toplam kullanıcı sayısı ve role göre dağılım.
typedef UserCounts = ({int total, Map<UserRole, int> byRole});

/// Grafikte rollerin sırası: üyeden platform yöneticisine.
const List<UserRole> dashboardRoleOrder = [
  UserRole.member,
  UserRole.trainer,
  UserRole.gymOwner,
  UserRole.superAdmin,
];

final userCountsProvider = FutureProvider.autoDispose<UserCounts>((ref) async {
  final repository = ref.watch(userRepositoryProvider);
  final counts = await Future.wait([
    repository.countUsers(),
    for (final role in dashboardRoleOrder) repository.countUsers(role: role),
  ]);
  return (
    total: counts.first,
    byRole: {
      for (var index = 0; index < dashboardRoleOrder.length; index++)
        dashboardRoleOrder[index]: counts[index + 1],
    },
  );
});
