// P-7.4 – S35 Giriş-çıkış ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/visit_utils.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/gym.dart';
import '../../models/gym_visit.dart';
import '../../providers/membership/members_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../providers/visit/check_in_controller.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/search_field.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';
import 'qr_scanner_view.dart';
import 'visit_tile.dart';

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({super.key});

  static const List<String> tabLabels = [
    'QR Okut',
    'Elle',
    'İçeridekiler',
    'Bugün',
  ];
  static const String checkInLabel = 'Giriş yap';
  static const String checkOutLabel = 'Çıkış yap';

  @override
  ConsumerState<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends ConsumerState<CheckInScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: CheckInScreen.tabLabels.length,
    vsync: this,
  );

  @override
  void initState() {
    super.initState();
    // Sekme değişince gövde yeniden çizilir; kamera yalnızca "QR Okut"
    // sekmesi görünürken ağaçtadır.
    _tabs.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Sayaç, açık kayıt sayısıyla ekranı bekletmeden eşitlenir (BR-VIS-11).
    ref.watch(occupancyReconcileProvider);
    return Scaffold(
      appBar: AppBar(title: Text(Routes.gymCheckIn.title)),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                Spacing.screen,
                Spacing.sm,
                Spacing.screen,
                0,
              ),
              child: _OccupancyCard(),
            ),
            TabBar(
              controller: _tabs,
              tabs: [
                for (final label in CheckInScreen.tabLabels) Tab(text: label),
              ],
            ),
            Expanded(
              child: switch (_tabs.index) {
                0 => _ScanTab(onManualEntry: () => _tabs.animateTo(1)),
                1 => const _ManualTab(),
                2 => const _InsideTab(),
                _ => const _TodayTab(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

StatusTone _occupancyTone(OccupancyLevel level) {
  return switch (level) {
    OccupancyLevel.calm => StatusTone.positive,
    OccupancyLevel.normal => StatusTone.warning,
    OccupancyLevel.busy => StatusTone.negative,
  };
}

/// Doluluk kartı: içerideki kişi / kapasite ve doluluk etiketi. Salon kaydı
/// canlı dinlendiği için giriş ve çıkıştan sonra kendiliğinden değişir.
// BR-VIS-12
class _OccupancyCard extends ConsumerWidget {
  const _OccupancyCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return AsyncValueView<Gym?>(
      value: ref.watch(currentGymProvider),
      onRetry: () => ref.invalidate(currentGymProvider),
      builder: (gym) {
        final current = gym?.currentOccupancy ?? 0;
        final capacity = gym?.settings.capacity ?? 0;
        final level = VisitUtils.occupancyLevel(current, capacity);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Row(
              children: [
                Icon(Icons.groups_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: Spacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Anlık doluluk', style: theme.textTheme.bodySmall),
                      Text(
                        Formatters.occupancy(current, capacity),
                        key: const ValueKey('occupancy-value'),
                        style: theme.textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
                StatusChip(label: level.label, tone: _occupancyTone(level)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Son işlemin sonuç kartı: giriş yeşil, çıkış mavi, ret kırmızı. Üyenin adı
/// biliniyorsa her zaman gösterilir (BR-VIS-06).
class VisitResultCard extends StatelessWidget {
  const VisitResultCard({super.key, required this.outcome});

  final VisitOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (tone, icon) = switch (outcome.kind) {
      VisitOutcomeKind.checkedIn => (StatusTone.positive, Icons.login),
      VisitOutcomeKind.checkedOut => (StatusTone.info, Icons.logout),
      VisitOutcomeKind.rejected => (StatusTone.negative, Icons.block),
    };
    final colors = ThemeColors.status(tone, theme.brightness);
    final name = outcome.memberName;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Spacing.lg),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(Spacing.radius),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.foreground, size: 32),
          const SizedBox(width: Spacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name != null)
                  Text(
                    name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.foreground,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                Text(
                  outcome.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.foreground,
                  ),
                ),
                for (final detail in outcome.details)
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.foreground,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sekmelerin üstünde: süren işlem çubuğu ve son işlemin sonuç kartı.
class _ResultArea extends ConsumerWidget {
  const _ResultArea();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(checkInControllerProvider);
    final outcome = state.outcome;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.isBusy) const LinearProgressIndicator(),
        if (outcome != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.md),
            child: VisitResultCard(outcome: outcome),
          ),
      ],
    );
  }
}

/// "QR Okut": kamera görüntüsü ve son işlemin sonucu.
class _ScanTab extends ConsumerWidget {
  const _ScanTab({required this.onManualEntry});

  final VoidCallback onManualEntry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final buildScanner = ref.watch(qrScannerBuilderProvider);
    return Padding(
      padding: const EdgeInsets.all(Spacing.screen),
      child: Column(
        children: [
          const _ResultArea(),
          Expanded(
            child: buildScanner(
              onCode: (code) =>
                  ref.read(checkInControllerProvider.notifier).processQr(code),
              onManualEntry: onManualEntry,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Elle": ada göre üye arama; seçilen üye için giriş ya da çıkış.
class _ManualTab extends ConsumerStatefulWidget {
  const _ManualTab();

  @override
  ConsumerState<_ManualTab> createState() => _ManualTabState();
}

class _ManualTabState extends ConsumerState<_ManualTab> {
  /// Arama en az bu kadar karakterle yapılır.
  static const int minSearchLength = 2;

  String _search = '';

  @override
  Widget build(BuildContext context) {
    final isBusy = ref.watch(checkInControllerProvider).isBusy;
    // İçerideki üyelerde düğme "Çıkış yap" olur.
    final insideIds = {
      for (final visit in ref.watch(openVisitsProvider).value ?? <GymVisit>[])
        visit.memberId,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screen,
        Spacing.screen,
        Spacing.screen,
        0,
      ),
      child: Column(
        children: [
          SearchField(
            hintText: 'Üye adına göre ara',
            onChanged: (value) => setState(() => _search = value),
          ),
          const SizedBox(height: Spacing.md),
          const _ResultArea(),
          Expanded(
            child: _search.length < minSearchLength
                ? const EmptyState(
                    icon: Icons.search,
                    title: 'Aramak için en az 2 karakter yazın',
                  )
                : AsyncValueView<List<AppUser>>(
                    value: ref.watch(gymMembersProvider(_search)),
                    onRetry: () => ref.invalidate(gymMembersProvider(_search)),
                    isEmpty: (items) => items.isEmpty,
                    empty: const EmptyState(
                      icon: Icons.search_off,
                      title: AppStrings.noSearchResults,
                    ),
                    builder: (items) => ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final member = items[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: UserAvatar(name: member.fullName),
                          title: Text(
                            member.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: FilledButton.tonal(
                            onPressed: isBusy
                                ? null
                                : () => ref
                                      .read(checkInControllerProvider.notifier)
                                      .processMember(
                                        member.id,
                                        VisitMethod.manual,
                                      ),
                            child: Text(
                              insideIds.contains(member.id)
                                  ? CheckInScreen.checkOutLabel
                                  : CheckInScreen.checkInLabel,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// "İçeridekiler": çıkışı yapılmamış kayıtlar; satırda "Çıkış yap".
class _InsideTab extends ConsumerWidget {
  const _InsideTab();

  Future<void> _checkOut(
    BuildContext context,
    WidgetRef ref,
    GymVisit visit,
  ) async {
    final controller = ref.read(checkInControllerProvider.notifier);
    await controller.checkOutVisit(visit);
    if (!context.mounted) return;
    final outcome = ref.read(checkInControllerProvider).outcome;
    if (outcome != null) {
      showAppMessage(context, '${visit.memberName}: ${outcome.title}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = ref.watch(checkInControllerProvider).isBusy;
    return AsyncValueView<List<GymVisit>>(
      value: ref.watch(openVisitsProvider),
      onRetry: () => ref.invalidate(openVisitsProvider),
      isEmpty: (items) => items.isEmpty,
      empty: const EmptyState(
        icon: Icons.meeting_room_outlined,
        title: 'İçeride kimse yok',
      ),
      builder: (items) => ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.screen),
        itemCount: items.length,
        itemBuilder: (context, index) => VisitTile(
          visit: items[index],
          showMemberName: true,
          trailing: TextButton(
            onPressed: isBusy
                ? null
                : () => _checkOut(context, ref, items[index]),
            child: const Text(CheckInScreen.checkOutLabel),
          ),
        ),
      ),
    );
  }
}

/// "Bugün": bugünün bütün giriş-çıkış kayıtları, yeniden eskiye.
class _TodayTab extends ConsumerWidget {
  const _TodayTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView<List<GymVisit>>(
      value: ref.watch(todayVisitsProvider),
      onRetry: () => ref.invalidate(todayVisitsProvider),
      isEmpty: (items) => items.isEmpty,
      empty: const EmptyState(
        icon: Icons.event_available_outlined,
        title: 'Bugün giriş kaydı yok',
      ),
      builder: (items) => ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.screen),
        itemCount: items.length,
        itemBuilder: (context, index) =>
            VisitTile(visit: items[index], showMemberName: true),
      ),
    );
  }
}
