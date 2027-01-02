// P-13.4 – S29 Salon ana sayfası
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/membership_utils.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/gym.dart';
import '../../providers/dashboard/gym_home_providers.dart';
import '../../providers/membership/members_providers.dart';
import '../../providers/membership/package_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/dashboard_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/secondary_button.dart';
import '../member/member_home_screen.dart' show OccupancySummary;

class GymHomeScreen extends ConsumerWidget {
  const GymHomeScreen({super.key});

  static const String noPackagesMessage =
      'Üyelik verebilmek için önce paket tanımlayın.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gymName = ref.watch(
      currentGymProvider.select((gym) => gym.value?.name),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(gymName ?? AppStrings.appName),
        actions: const [NotificationBell()],
      ),
      body: SafeArea(
        child: AsyncValueView<AppUser?>(
          value: ref.watch(currentUserProvider),
          onRetry: () => ref.invalidate(currentUserProvider),
          isEmpty: (user) => user == null,
          empty: const EmptyState(
            icon: Icons.person_off_outlined,
            title: 'Oturum bilgisi alınamadı',
          ),
          builder: (_) => const _GymDashboard(),
        ),
      ),
    );
  }
}

class _GymDashboard extends ConsumerWidget {
  const _GymDashboard();

  /// Sayım kartını yeniler (aşağı çekince).
  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(gymTodayVisitCountProvider);
    await ref.read(gymTodayVisitCountProvider.future).catchError((_) => 0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Ekran açıldığında üyelik modülünün iki toplu güncellemesi çalışır:
    // dondurma hakkı dolanlar devam ettirilir, süresi dolanlar kapatılır.
    // BR-MBR-11, BR-MBR-13
    ref.watch(membershipMaintenanceProvider);
    final permissions = ref.watch(permissionsProvider);
    final gym = ref.watch(currentGymProvider);
    // BR-DSH-02: hedef ekranını açamayan kullanıcıya kart gösterilmez.
    bool canOpen(AppRoute route) => route.isOpenTo(permissions);
    final packages = ref.watch(gymPackagesProvider);
    final needsPackage =
        canOpen(Routes.gymPackages) &&
        packages.hasValue &&
        packages.requireValue.isEmpty;
    void openCheckIn() => context.go(Routes.gymCheckIn.location());
    void openMembers() => context.go(Routes.gymMembers.location());
    void openMember(String memberId) =>
        context.push(Routes.gymMemberDetail.location({'memberId': memberId}));

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        padding: const EdgeInsets.all(Spacing.screen),
        children: [
          if (gym.value?.status == GymStatus.suspended) ...[
            const SuspendedGymBanner(),
            const SizedBox(height: Spacing.lg),
          ],
          if (needsPackage) ...[
            InfoBanner(
              message: GymHomeScreen.noPackagesMessage,
              action: TextButton(
                onPressed: () => context.push(Routes.gymPackages.location()),
                child: const Text('Paketler'),
              ),
            ),
            const SizedBox(height: Spacing.lg),
          ],
          DashboardGrid(
            children: [
              if (canOpen(Routes.gymCheckIn))
                AsyncDashboardCard<Gym?>(
                  title: 'İçeride',
                  icon: Icons.groups_outlined,
                  value: gym,
                  onRetry: () => ref.invalidate(currentGymProvider),
                  onTap: openCheckIn,
                  builder: (gym) => OccupancySummary(gym),
                ),
              if (canOpen(Routes.gymMembers))
                AsyncDashboardCard<int>(
                  title: 'Etkin üye',
                  icon: Icons.card_membership_outlined,
                  value: ref.watch(gymActiveMemberCountProvider),
                  onRetry: () => ref.invalidate(gymMembershipsProvider),
                  onTap: openMembers,
                  builder: (count) => DashboardValue('$count'),
                ),
              if (canOpen(Routes.gymCheckIn))
                AsyncDashboardCard<int>(
                  title: 'Bugünkü giriş',
                  icon: Icons.login,
                  value: ref.watch(gymTodayVisitCountProvider),
                  onRetry: () => ref.invalidate(gymTodayVisitCountProvider),
                  onTap: openCheckIn,
                  builder: (count) => DashboardValue('$count'),
                ),
              if (canOpen(Routes.gymReports))
                AsyncDashboardCard<double>(
                  title: 'Bu ayın geliri',
                  icon: Icons.payments_outlined,
                  value: ref.watch(gymMonthRevenueProvider),
                  onRetry: () => ref.invalidate(gymMonthRevenueProvider),
                  onTap: () => context.go(Routes.gymReports.location()),
                  builder: (total) => DashboardValue(Formatters.money(total)),
                ),
              if (canOpen(Routes.gymMemberDetail))
                AsyncDashboardCard<List<MemberRow>>(
                  title: 'Üyelik bekleyenler',
                  icon: Icons.person_add_alt_outlined,
                  value: ref.watch(membershipWaitersProvider),
                  onRetry: () => ref.invalidate(gymMembersProvider('')),
                  builder: (rows) => MemberRowsSummary(
                    rows: rows,
                    emptyMessage: 'Üyelik bekleyen yok',
                    onOpen: openMember,
                    onSeeAll: openMembers,
                  ),
                ),
              if (canOpen(Routes.gymMemberDetail))
                AsyncDashboardCard<List<MemberRow>>(
                  title: 'Yakında bitecekler',
                  icon: Icons.hourglass_bottom,
                  value: ref.watch(expiringSoonRowsProvider),
                  onRetry: () => ref.invalidate(gymMembershipsProvider),
                  builder: (rows) => MemberRowsSummary(
                    rows: rows,
                    emptyMessage: 'Yakında bitecek üyelik yok',
                    showRemaining: true,
                    onOpen: openMember,
                    onSeeAll: openMembers,
                  ),
                ),
              DashboardCard(
                title: 'Hızlı işlemler',
                icon: Icons.bolt_outlined,
                child: Wrap(
                  spacing: Spacing.sm,
                  runSpacing: Spacing.sm,
                  children: [
                    if (canOpen(Routes.gymCheckIn))
                      SecondaryButton(
                        label: 'Giriş-çıkış',
                        icon: Icons.qr_code_scanner,
                        expand: false,
                        onPressed: openCheckIn,
                      ),
                    if (canOpen(Routes.gymMembers))
                      SecondaryButton(
                        label: 'Üyeler',
                        icon: Icons.people_outline,
                        expand: false,
                        onPressed: openMembers,
                      ),
                    if (canOpen(Routes.gymPackages))
                      SecondaryButton(
                        label: 'Paketler',
                        icon: Icons.sell_outlined,
                        expand: false,
                        onPressed: () =>
                            context.push(Routes.gymPackages.location()),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Üye listesi kartının içeriği: ilk beş üye; fazlası için "+n kişi daha" ve
/// "Tümünü gör". Satıra dokununca üyenin ayrıntısı açılır.
class MemberRowsSummary extends StatelessWidget {
  const MemberRowsSummary({
    super.key,
    required this.rows,
    required this.emptyMessage,
    required this.onOpen,
    required this.onSeeAll,
    this.showRemaining = false,
  });

  final List<MemberRow> rows;
  final String emptyMessage;
  final ValueChanged<String> onOpen;
  final VoidCallback onSeeAll;

  /// true ise adın altında üyeliğin kalan süresi yazar.
  final bool showRemaining;

  /// Kartta gösterilen en fazla üye sayısı.
  static const int visibleCount = 5;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return DashboardNote(emptyMessage);
    final now = DateTime.now();
    final extra = rows.length - visibleCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final row in rows.take(visibleCount))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              row.user.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: showRemaining && row.membership != null
                ? Text(MembershipUtils.remainingLabel(row.membership!, now))
                : null,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => onOpen(row.user.id),
          ),
        if (extra > 0)
          Wrap(
            spacing: Spacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DashboardNote('+$extra kişi daha'),
              TextButton(onPressed: onSeeAll, child: const Text('Tümünü gör')),
            ],
          ),
      ],
    );
  }
}
