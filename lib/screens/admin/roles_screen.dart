// P-4.3 – S42 Roller ve yetkiler ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../models/enums.dart';
import '../../models/role.dart';
import '../../providers/user/roles_controller.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';

class RolesScreen extends ConsumerWidget {
  const RolesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(Routes.adminRoles.title)),
      body: SafeArea(
        child: AsyncValueView<List<Role>>(
          value: ref.watch(rolesProvider),
          onRetry: () => ref.invalidate(rolesProvider),
          isEmpty: (roles) => roles.isEmpty,
          empty: const EmptyState(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Rol kaydı bulunamadı',
          ),
          builder: (roles) => ListView.separated(
            padding: const EdgeInsets.all(Spacing.screen),
            itemCount: roles.length,
            separatorBuilder: (_, _) => const SizedBox(height: Spacing.md),
            itemBuilder: (context, index) => _RoleCard(role: roles[index]),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends ConsumerWidget {
  const _RoleCard({required this.role});

  final Role role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final userCount = ref.watch(roleUserCountProvider(role.id)).value;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RolePermissionsScreen(roleCode: role.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(role.name, style: theme.textTheme.titleMedium),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: Spacing.xs),
              Text(role.description, style: theme.textTheme.bodyMedium),
              const SizedBox(height: Spacing.sm),
              Text(
                '${role.permissions.length} yetki • '
                '${userCount == null ? '…' : '$userCount kullanıcı'}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bir rolün yetkileri; gruplara göre başlıklar altında, her biri açıklaması
/// ve bir anahtarla.
class RolePermissionsScreen extends ConsumerStatefulWidget {
  const RolePermissionsScreen({super.key, required this.roleCode});

  final String roleCode;

  @override
  ConsumerState<RolePermissionsScreen> createState() =>
      _RolePermissionsScreenState();
}

class _RolePermissionsScreenState extends ConsumerState<RolePermissionsScreen> {
  /// Anahtarlar "Kaydet"e kadar yalnızca ekranda değişir; null ise kayıttaki
  /// liste gösterilir.
  Set<String>? _draft;

  Future<void> _save(Role role, Set<String> selected) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Yetkileri kaydet',
      message:
          'Bu değişiklik ${role.name} rolündeki tüm kullanıcıları anında '
          'etkiler.',
      confirmLabel: AppStrings.save,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(rolesControllerProvider.notifier)
        .savePermissions(role, selected.toList());
    if (ok && mounted) {
      setState(() => _draft = null);
      showAppMessage(context, 'Yetkiler kaydedildi.');
    }
  }

  Future<void> _reset(Role role) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Varsayılana dön',
      message:
          '${role.name} rolünün yetkileri başlangıçtaki listeye dönecek. Bu '
          'değişiklik ${role.name} rolündeki tüm kullanıcıları anında etkiler.',
      confirmLabel: 'Varsayılana dön',
    );
    if (!confirmed) return;
    final ok = await ref
        .read(rolesControllerProvider.notifier)
        .resetToDefault(role);
    if (ok && mounted) {
      setState(() => _draft = null);
      showAppMessage(context, 'Yetkiler varsayılana döndürüldü.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final roles = ref.watch(rolesProvider);
    final isSaving = ref.watch(rolesControllerProvider).isLoading;
    ref.listen(rolesControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final role = roles.value
        ?.where((item) => item.id == widget.roleCode)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(role?.name ?? Routes.adminRoles.title)),
      body: SafeArea(
        child: AsyncValueView<List<Role>>(
          value: roles,
          onRetry: () => ref.invalidate(rolesProvider),
          isEmpty: (_) => role == null,
          empty: const EmptyState(title: AppStrings.errorNotFound),
          builder: (_) => _buildBody(role!, isSaving),
        ),
      ),
    );
  }

  Widget _buildBody(Role role, bool isSaving) {
    // Platform Yöneticisi rolü salt okunurdur; anahtarlar kilitlidir.
    // BR-USR-07
    final isLocked = role.isSystem || role.id == UserRole.superAdmin.value;
    final saved = role.permissions.toSet();
    final selected = _draft ?? saved;
    final isDirty =
        selected.length != saved.length || !selected.containsAll(saved);
    // Platform yetkileri diğer rollerin listesinde hiç gösterilmez.
    final groups = {
      for (final entry in Permissions.groups.entries)
        if (isLocked || entry.value != Permissions.platform)
          entry.key: entry.value,
    };

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Spacing.screen),
            children: [
              if (isLocked) ...[
                const InfoBanner(
                  message:
                      'Platform Yöneticisi tüm yetkilere sahiptir; bu rolün '
                      'yetkileri düzenlenemez.',
                  tone: StatusTone.info,
                  icon: Icons.lock_outline,
                ),
                const SizedBox(height: Spacing.md),
              ],
              for (final group in groups.entries) ...[
                SectionHeader(title: group.key),
                for (final code in group.value)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(Permissions.descriptions[code] ?? code),
                    subtitle: Text(code),
                    value: isLocked || selected.contains(code),
                    onChanged: isLocked || isSaving
                        ? null
                        : (value) => setState(() {
                            final next = {...selected};
                            value ? next.add(code) : next.remove(code);
                            _draft = next;
                          }),
                  ),
                const SizedBox(height: Spacing.md),
              ],
            ],
          ),
        ),
        if (!isLocked)
          Padding(
            padding: const EdgeInsets.all(Spacing.screen),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PrimaryButton(
                  label: AppStrings.save,
                  isLoading: isSaving,
                  onPressed: isDirty ? () => _save(role, selected) : null,
                ),
                TextButton(
                  onPressed: isSaving ? null : () => _reset(role),
                  child: const Text('Varsayılana dön'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
