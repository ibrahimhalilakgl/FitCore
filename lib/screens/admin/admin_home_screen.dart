// P-13.5 – S38 Yönetici ana sayfası
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../models/gym_application.dart';
import '../../providers/dashboard/admin_home_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/dashboard_card.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/report_charts.dart';
import '../../widgets/status_chip.dart';
import 'gym_applications_screen.dart' show applicationTone;

class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  /// Sayıları yeniler (aşağı çekince).
  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(pendingApplicationCountProvider)
      ..invalidate(gymCountsProvider)
      ..invalidate(userCountsProvider);
    await ref.read(userCountsProvider.future).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    // BR-DSH-02: hedef ekranını açamayan kullanıcıya kart gösterilmez.
    bool canOpen(AppRoute route) => route.isOpenTo(permissions);
    void openApplications() => context.go(Routes.adminApplications.location());
    void openUsers() => context.go(Routes.adminUsers.location());
    final userCounts = ref.watch(userCountsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appName),
        actions: const [NotificationBell()],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: ListView(
            padding: const EdgeInsets.all(Spacing.screen),
            children: [
              DashboardGrid(
                children: [
                  if (canOpen(Routes.adminApplications))
                    AsyncDashboardCard<int>(
                      title: 'Bekleyen başvurular',
                      icon: Icons.assignment_late_outlined,
                      value: ref.watch(pendingApplicationCountProvider),
                      onRetry: () =>
                          ref.invalidate(pendingApplicationCountProvider),
                      onTap: openApplications,
                      builder: (count) => PendingApplicationsSummary(count),
                    ),
                  if (canOpen(Routes.adminGyms))
                    AsyncDashboardCard<GymCounts>(
                      title: 'Salonlar',
                      icon: Icons.storefront_outlined,
                      value: ref.watch(gymCountsProvider),
                      onRetry: () => ref.invalidate(gymCountsProvider),
                      onTap: () => context.go(Routes.adminGyms.location()),
                      builder: (counts) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DashboardValue('${counts.active} etkin'),
                          DashboardNote('${counts.suspended} askıda'),
                        ],
                      ),
                    ),
                  if (canOpen(Routes.adminUsers))
                    AsyncDashboardCard<UserCounts>(
                      title: 'Kullanıcılar',
                      icon: Icons.people_outline,
                      value: userCounts,
                      onRetry: () => ref.invalidate(userCountsProvider),
                      onTap: openUsers,
                      builder: (counts) => DashboardValue('${counts.total}'),
                    ),
                  if (canOpen(Routes.adminUsers))
                    AsyncDashboardCard<UserCounts>(
                      title: 'Role göre dağılım',
                      icon: Icons.bar_chart,
                      value: userCounts,
                      onRetry: () => ref.invalidate(userCountsProvider),
                      onTap: openUsers,
                      builder: (counts) => RoleDistributionChart(counts),
                    ),
                  if (canOpen(Routes.adminApplications))
                    AsyncDashboardCard<List<GymApplication>>(
                      title: 'Son başvurular',
                      icon: Icons.history,
                      value: ref.watch(latestApplicationsProvider),
                      onRetry: () => ref.invalidate(latestApplicationsProvider),
                      onTap: openApplications,
                      builder: (items) => LatestApplicationsSummary(items),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bekleyen başvuru sayısı; sıfırdan büyükse "İnceleme bekliyor" etiketiyle
/// vurgulanır (vurgu yalnızca renkle verilmez).
class PendingApplicationsSummary extends StatelessWidget {
  const PendingApplicationsSummary(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Spacing.md,
      runSpacing: Spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DashboardValue('$count'),
        if (count > 0)
          const StatusChip(
            label: 'İnceleme bekliyor',
            tone: StatusTone.warning,
          ),
      ],
    );
  }
}

/// Dört rolün kullanıcı sayısı; çubuk grafik.
class RoleDistributionChart extends StatelessWidget {
  const RoleDistributionChart(this.counts, {super.key});

  final UserCounts counts;

  @override
  Widget build(BuildContext context) {
    final entries = <ChartEntry>[
      for (final role in dashboardRoleOrder)
        (label: role.label, value: (counts.byRole[role] ?? 0).toDouble()),
    ];
    return SimpleBarChart(
      entries: entries,
      formatValue: (value) => value.round().toString(),
      semanticLabel:
          'Role göre kullanıcı sayısı: '
          '${entries.map((e) => '${e.label} ${e.value.round()}').join(', ')}',
      axisWidth: 32,
      // Dört rol adı da yazılır; uzun adlar iki satıra bölünür.
      labelWidth: 56,
      labelLines: 2,
      wholeNumbers: true,
    );
  }
}

/// En yeni beş başvuru: salon adı, başvuran, tarih ve durum etiketi.
class LatestApplicationsSummary extends StatelessWidget {
  const LatestApplicationsSummary(this.applications, {super.key});

  final List<GymApplication> applications;

  @override
  Widget build(BuildContext context) {
    if (applications.isEmpty) return const DashboardNote('Henüz başvuru yok');
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final application in applications)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  application.gymName,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Spacing.xs),
                Wrap(
                  spacing: Spacing.sm,
                  runSpacing: Spacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(
                      label: application.status.label,
                      tone: applicationTone(application.status),
                    ),
                    DashboardNote(
                      [
                        application.applicantName,
                        if (application.createdAt != null)
                          AppDateUtils.date(application.createdAt!),
                      ].join(' • '),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
