// P-5.5 – S40 Salonlar ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/gym.dart';
import '../../providers/gym/gyms_admin_controller.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/search_field.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';

StatusTone _gymTone(GymStatus status) =>
    status == GymStatus.active ? StatusTone.positive : StatusTone.negative;

class GymsScreen extends ConsumerStatefulWidget {
  const GymsScreen({super.key});

  @override
  ConsumerState<GymsScreen> createState() => _GymsScreenState();
}

class _GymsScreenState extends ConsumerState<GymsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final gyms = ref.watch(allGymsProvider(_search));
    ref.listen(gymsAdminControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(Routes.adminGyms.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(Spacing.screen),
              child: SearchField(
                hintText: 'Salon adına göre ara',
                onChanged: (value) => setState(() => _search = value),
              ),
            ),
            Expanded(
              child: AsyncValueView<List<Gym>>(
                value: gyms,
                onRetry: () => ref.invalidate(allGymsProvider(_search)),
                isEmpty: (items) => items.isEmpty,
                empty: EmptyState(
                  icon: Icons.store_outlined,
                  title: _search.isEmpty
                      ? 'Henüz kayıtlı salon yok'
                      : AppStrings.noSearchResults,
                  description: _search.isEmpty
                      ? 'Salonlar, başvurular onaylandıkça burada görünür.'
                      : null,
                ),
                builder: (items) => ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final gym = items[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: ThemeColors.fromHex(gym.themeColor),
                        foregroundColor: Colors.white,
                        child: Text(Formatters.initials(gym.name)),
                      ),
                      title: Text(
                        gym.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(gym.city),
                      trailing: StatusChip(
                        label: gym.status.label,
                        tone: _gymTone(gym.status),
                      ),
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) => GymAdminDetailSheet(gym: gym),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Salon bilgileri, yöneticisi ve "Askıya al" / "Yeniden aç" işlemi.
class GymAdminDetailSheet extends ConsumerWidget {
  const GymAdminDetailSheet({super.key, required this.gym});

  final Gym gym;

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final isActive = gym.status == GymStatus.active;
    final confirmed = await ConfirmDialog.show(
      context,
      title: isActive ? 'Salonu askıya al' : 'Salonu yeniden aç',
      message: isActive
          ? '${gym.name} salon listesinde görünmeyecek; bu salonda yeni '
                'üyelik, giriş kaydı ve randevu oluşturulamayacak. Mevcut '
                'veriler silinmez.'
          : '${gym.name} yeniden salon listesinde görünecek ve işlemlere '
                'açılacak.',
      confirmLabel: isActive ? 'Askıya al' : 'Yeniden aç',
      isDestructive: isActive,
    );
    if (!confirmed) return;
    final controller = ref.read(gymsAdminControllerProvider.notifier);
    final ok = isActive
        ? await controller.suspend(gym)
        : await controller.reactivate(gym);
    if (ok && context.mounted) {
      Navigator.of(context).pop();
      showAppMessage(
        context,
        isActive ? 'Salon askıya alındı.' : 'Salon yeniden açıldı.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final owner = ref.watch(userByIdProvider(gym.ownerId)).value;
    final isBusy = ref.watch(gymsAdminControllerProvider).isLoading;
    final createdAt = gym.createdAt;
    final isActive = gym.status == GymStatus.active;
    final rows = <(String, String)>[
      ('Şehir', gym.city),
      ('Adres', gym.address),
      ('Telefon', gym.phone),
      ('Yönetici', owner?.fullName ?? '…'),
      ('Yönetici e-postası', owner?.email ?? '…'),
      ('Kapasite', '${gym.settings.capacity} kişi'),
      if (createdAt != null) ('Kayıt tarihi', AppDateUtils.date(createdAt)),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(gym.name, style: theme.textTheme.titleLarge),
                ),
                StatusChip(label: gym.status.label, tone: _gymTone(gym.status)),
              ],
            ),
            const SizedBox(height: Spacing.md),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 130,
                      child: Text(
                        label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(child: Text(value)),
                  ],
                ),
              ),
            PermissionGate(
              permission: Permissions.gymReview,
              child: Padding(
                padding: const EdgeInsets.only(top: Spacing.lg),
                child: SecondaryButton(
                  label: isActive ? 'Askıya al' : 'Yeniden aç',
                  icon: isActive
                      ? Icons.pause_circle_outline
                      : Icons.play_circle_outline,
                  isLoading: isBusy,
                  onPressed: () => _toggle(context, ref),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
