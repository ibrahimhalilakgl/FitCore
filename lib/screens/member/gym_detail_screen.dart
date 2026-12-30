// P-5.3, P-6.2 – S12 Salon detayı ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/gym_rules.dart';
import '../../models/gym.dart';
import '../../models/membership_package.dart';
import '../../providers/gym/gym_list_controller.dart';
import '../../providers/gym/gym_lookup_provider.dart';
import '../../providers/membership/package_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';

class GymDetailScreen extends ConsumerWidget {
  const GymDetailScreen({super.key, required this.gymId});

  final String gymId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gym = ref.watch(gymByIdProvider(gymId));
    ref.listen(gymJoinControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    return Scaffold(
      appBar: AppBar(title: Text(gym.value?.name ?? Routes.gymDetail.title)),
      body: SafeArea(
        child: AsyncValueView<Gym?>(
          value: gym,
          onRetry: () => ref.invalidate(gymByIdProvider(gymId)),
          isEmpty: (item) => item == null,
          empty: const EmptyState(
            icon: Icons.store_outlined,
            title: AppStrings.errorNotFound,
          ),
          builder: (item) => _GymDetail(gym: item!),
        ),
      ),
    );
  }
}

class _GymDetail extends ConsumerWidget {
  const _GymDetail({required this.gym});

  final Gym gym;

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Bu salona katıl',
      message:
          '${gym.name} salonuna bağlanacaksınız. Üyeliğinizi salon yönetimi '
          'tanımlayacak.',
      confirmLabel: 'Bu salona katıl',
    );
    if (!confirmed) return;
    final ok = await ref.read(gymJoinControllerProvider.notifier).join(gym.id);
    if (ok && context.mounted) {
      showAppMessage(context, '${gym.name} salonuna katıldınız.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final myGymId = ref.watch(currentUserProvider).value?.gymId;
    final isJoining = ref.watch(gymJoinControllerProvider).isLoading;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.screen),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: ThemeColors.fromHex(gym.themeColor),
                    foregroundColor: Colors.white,
                    child: Text(Formatters.initials(gym.name)),
                  ),
                  const SizedBox(width: Spacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(gym.name, style: theme.textTheme.titleLarge),
                        Text(gym.city, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  // Kullanıcı zaten bu salona bağlıysa düğme yerine etiket.
                  if (myGymId == gym.id)
                    const StatusChip(
                      label: 'Salonunuz',
                      tone: StatusTone.positive,
                    ),
                ],
              ),
              if (gym.description != null) ...[
                const SizedBox(height: Spacing.lg),
                Text(gym.description!),
              ],
              const SizedBox(height: Spacing.lg),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.place_outlined),
                title: Text(gym.address),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.phone_outlined),
                title: Text(gym.phone),
              ),
              const SizedBox(height: Spacing.sm),
              const SectionHeader(title: 'Çalışma saatleri'),
              for (final day in DayHours.weekdays)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                  child: Row(
                    children: [
                      Expanded(child: Text(GymHours.dayLabels[day]!)),
                      Text(GymHours.rangeText(gym.workingHours[day])),
                    ],
                  ),
                ),
              const SizedBox(height: Spacing.lg),
              const SectionHeader(title: 'Paketler'),
              _PackagesSection(gymId: gym.id),
              const SizedBox(height: Spacing.xl),
              if (myGymId == null)
                PermissionGate(
                  permission: Permissions.gymJoin,
                  child: PrimaryButton(
                    label: 'Bu salona katıl',
                    isLoading: isJoining,
                    onPressed: () => _join(context, ref),
                  ),
                )
              else if (myGymId != gym.id)
                const InfoBanner(message: 'Başka bir salona bağlısınız.'),
            ],
          ),
        ),
      ),
    );
  }
}

// P-6.2
/// Salonun etkin paketleri: ad, süre, fiyat.
class _PackagesSection extends ConsumerWidget {
  const _PackagesSection({required this.gymId});

  final String gymId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return AsyncValueView<List<MembershipPackage>>(
      value: ref.watch(activePackagesOfGymProvider(gymId)),
      onRetry: () => ref.invalidate(activePackagesOfGymProvider(gymId)),
      isEmpty: (items) => items.isEmpty,
      empty: Text(
        'Bu salonun tanımlı paketi yok.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      builder: (items) => Column(
        children: [
          for (final package in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(package.name, style: theme.textTheme.titleSmall),
                        Text(
                          '${package.durationDays} gün',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    Formatters.money(package.price),
                    style: theme.textTheme.titleSmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
