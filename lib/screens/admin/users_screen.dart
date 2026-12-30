// P-4.2 – S41 Kullanıcı yönetimi ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/user_rules.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../providers/gym/gym_lookup_provider.dart';
import '../../providers/user/user_providers.dart';
import '../../providers/user/users_list_controller.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_chips_bar.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/search_field.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';

class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  /// Süzgeçte "Tümü" seçeneğini gösteren anahtar.
  static const String allRoles = 'all';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(usersListProvider);
    final controller = ref.read(usersListProvider.notifier);
    final selectedRole = list.value?.role;
    ref.listen(userAdminControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(Routes.adminUsers.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.screen,
                Spacing.sm,
                Spacing.screen,
                Spacing.sm,
              ),
              child: SearchField(
                hintText: 'Ada göre ara',
                onChanged: controller.setSearch,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.screen),
              child: FilterChipsBar<String>(
                options: {
                  allRoles: 'Tümü',
                  for (final role in UserRole.values) role.value: role.label,
                },
                selected: selectedRole?.value ?? allRoles,
                onSelected: (value) => controller.setRole(
                  value == allRoles ? null : UserRole.fromValue(value),
                ),
              ),
            ),
            const SizedBox(height: Spacing.sm),
            Expanded(
              child: AsyncValueView<UsersListState>(
                value: list,
                onRetry: controller.refresh,
                isEmpty: (state) => state.users.isEmpty,
                empty: EmptyState(
                  icon: Icons.person_search_outlined,
                  title: (list.value?.search ?? '').isNotEmpty
                      ? AppStrings.noSearchResults
                      : 'Bu süzgece uyan kullanıcı yok',
                ),
                builder: (state) => _UserList(state: state),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserList extends ConsumerWidget {
  const _UserList({required this.state});

  final UsersListState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        // Sona yaklaşıldığında sonraki sayfa yüklenir (docs/05, Bölüm 9).
        if (notification.metrics.extentAfter < 300) {
          ref.read(usersListProvider.notifier).loadMore();
        }
        return false;
      },
      child: ListView.builder(
        itemCount: state.users.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= state.users.length) {
            return const Padding(
              padding: EdgeInsets.all(Spacing.lg),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final user = state.users[index];
          return ListTile(
            leading: UserAvatar(name: user.fullName),
            title: Text(
              user.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              user.email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusChip(label: user.role.label, tone: StatusTone.info),
                if (!user.isActive) ...[
                  const SizedBox(height: Spacing.xs),
                  const StatusChip(label: 'Pasif', tone: StatusTone.neutral),
                ],
              ],
            ),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) => UserDetailSheet(user: user),
            ),
          );
        },
      ),
    );
  }
}

/// Kullanıcının ayrıntısı ve yönetici işlemleri.
class UserDetailSheet extends ConsumerWidget {
  const UserDetailSheet({super.key, required this.user});

  final AppUser user;

  /// Salon yöneticisi olan hesap pasifleştirilirken gösterilen uyarı.
  // BR-USR-06
  static const String gymOwnerWarning =
      'Bu kullanıcı bir salonun yöneticisidir. Salon yönetilemez duruma '
      'gelir; salonu askıya almayı da değerlendirin.';

  Future<void> _changeRole(
    BuildContext context,
    WidgetRef ref,
    UserRole newRole,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Rolü değiştir',
      message:
          '${user.fullName} kullanıcısının rolü "${user.role.label}" yerine '
          '"${newRole.label}" olacak. Değişiklik anında geçerli olur.',
      confirmLabel: '${newRole.label} yap',
    );
    if (!confirmed) return;
    final ok = await ref
        .read(userAdminControllerProvider.notifier)
        .changeRole(user, newRole);
    if (ok && context.mounted) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Rol değiştirildi.');
    }
  }

  Future<void> _setActive(BuildContext context, WidgetRef ref) async {
    final deactivate = user.isActive;
    final warning = deactivate && user.role == UserRole.gymOwner
        ? '\n\n$gymOwnerWarning'
        : '';
    final confirmed = await ConfirmDialog.show(
      context,
      title: deactivate ? 'Hesabı pasifleştir' : 'Hesabı etkinleştir',
      message: deactivate
          ? '${user.fullName} uygulamadan çıkarılacak ve yeniden '
                'etkinleştirilene kadar giriş yapamayacak.$warning'
          : '${user.fullName} yeniden giriş yapabilecek.',
      confirmLabel: deactivate ? 'Hesabı pasifleştir' : 'Hesabı etkinleştir',
      isDestructive: deactivate,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(userAdminControllerProvider.notifier)
        .setActive(user, isActive: !deactivate);
    if (ok && context.mounted) {
      Navigator.of(context).pop();
      showAppMessage(
        context,
        deactivate ? 'Hesap pasifleştirildi.' : 'Hesap etkinleştirildi.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentUserId = ref.watch(currentUserProvider).value?.id;
    final isBusy = ref.watch(userAdminControllerProvider).isLoading;
    final gymId = user.gymId;
    final gymName = gymId == null
        ? 'Salona bağlı değil'
        : ref.watch(gymByIdProvider(gymId)).value?.name ?? '…';
    final createdAt = user.createdAt;
    // Hiçbir kullanıcı kendi rolünü ya da etkinlik durumunu değiştiremez;
    // kendi satırında işlem düğmeleri gösterilmez.
    // BR-USR-01
    final isSelf = user.id == currentUserId;
    final transitions = allowedRoleTransitions(user.role);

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
                UserAvatar(name: user.fullName, radius: 28),
                const SizedBox(width: Spacing.lg),
                Expanded(
                  child: Text(
                    user.fullName,
                    style: theme.textTheme.titleLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            _InfoRow(label: 'E-posta', value: user.email),
            _InfoRow(label: 'Rol', value: user.role.label),
            _InfoRow(label: 'Durum', value: user.isActive ? 'Etkin' : 'Pasif'),
            _InfoRow(label: 'Salon', value: gymName),
            if (user.phone != null)
              _InfoRow(label: 'Telefon', value: user.phone!),
            if (createdAt != null)
              _InfoRow(
                label: 'Kayıt tarihi',
                value: AppDateUtils.date(createdAt),
              ),
            if (!isSelf)
              PermissionGate(
                permission: Permissions.userManageAll,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: Spacing.lg),
                    for (final role in transitions) ...[
                      SecondaryButton(
                        label: 'Rolü değiştir: ${role.label}',
                        icon: Icons.swap_horiz,
                        isLoading: isBusy,
                        onPressed: () => _changeRole(context, ref, role),
                      ),
                      const SizedBox(height: Spacing.sm),
                    ],
                    SecondaryButton(
                      label: user.isActive
                          ? 'Hesabı pasifleştir'
                          : 'Hesabı etkinleştir',
                      icon: user.isActive
                          ? Icons.block_outlined
                          : Icons.check_circle_outline,
                      isLoading: isBusy,
                      onPressed: () => _setActive(context, ref),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
