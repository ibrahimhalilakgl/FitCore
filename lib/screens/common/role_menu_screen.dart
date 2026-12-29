// P-3.4 – "Menü" sekmesi: alt menüye sığmayan ekranların listesi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/spacing.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/user_avatar.dart';
import 'role_navigation.dart';

/// Alt menünün son sekmesi. Öğeler kullanıcının yetkilerine göre süzülür;
/// yetkisi olmayan öğeyi görmez (docs/05, Bölüm 3).
class RoleMenuScreen extends ConsumerWidget {
  const RoleMenuScreen({super.key, required this.navigation});

  final RoleNavigation navigation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final items = visibleNavItems(
      navigation.menuItems,
      permissions: ref.watch(permissionsProvider),
      hasGym: user?.gymId != null,
      gym: ref.watch(currentGymProvider).value,
    );
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.menu)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          children: [
            if (user != null)
              ListTile(
                leading: UserAvatar(name: user.fullName),
                title: Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(user.role.label),
              ),
            const Divider(),
            for (final item in items)
              ListTile(
                leading: Icon(item.icon, color: theme.colorScheme.primary),
                title: Text(item.label),
                trailing: const Icon(Icons.chevron_right),
                // Menüden açılan ekranlar alt menüsüz, geri okuyla açılır.
                onTap: () => context.push(item.route.path),
              ),
          ],
        ),
      ),
    );
  }
}
