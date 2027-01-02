// P-3.6, P-14.3 – İlk kurulum ekranı ve kurulum kapısı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/theme/spacing.dart';
import '../../providers/auth/auth_controller.dart';
import '../../providers/auth/setup_controller.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import 'auth_scaffold.dart';

/// Kullanıcının rolüne ait `roles` kaydı yoksa uygulamanın yerine kurulum
/// ekranını gösterir. Rol kayıtları yüklendiğinde (canlı dinlendiği için)
/// kendiliğinden uygulamaya döner. Ayrı bir rota değildir.
// BR-AUTH-07
class SetupGate extends ConsumerWidget {
  const SetupGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final role = ref.watch(currentRoleProvider);
    // P-14.3: rol kaydı okunamadıysa (hata) bu "rol yok" demek değildir;
    // kurulum ekranı yalnızca kayıt gerçekten yokken gösterilir.
    // BR-AUTH-09
    final isRoleMissing =
        user != null &&
        user.isActive &&
        role.hasValue &&
        !role.isLoading &&
        !role.hasError &&
        role.value == null;
    return isRoleMissing ? const SetupScreen() : child;
  }
}

class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key});

  static const String notReadyMessage = 'Sistem kurulumu henüz tamamlanmadı.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rol karşılaştırması yapılmaz: rolleri yalnızca role.manage yetkisi olan
    // (yani platform yöneticisi) yükleyebilir.
    final canSeed = ref
        .watch(permissionsProvider)
        .contains(Permissions.roleManage);
    final setup = ref.watch(setupControllerProvider);
    ref.listen(setupControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) showFailure(context, next.error!);
    });

    return AuthScaffold(
      title: canSeed ? 'İlk kurulum' : SetupScreen.notReadyMessage,
      subtitle: canSeed
          ? 'Sistemde henüz rol kaydı yok. Dört rolü varsayılan yetkileriyle '
                'yükleyerek kurulumu tamamlayın.'
          : 'Platform yöneticisi kurulumu tamamladığında uygulama '
                'kendiliğinden açılacak.',
      children: [
        if (canSeed) ...[
          PrimaryButton(
            label: 'Varsayılan rolleri yükle',
            icon: Icons.admin_panel_settings_outlined,
            isLoading: setup.isLoading,
            onPressed: () =>
                ref.read(setupControllerProvider.notifier).seedDefaultRoles(),
          ),
          const SizedBox(height: Spacing.sm),
        ],
        SecondaryButton(
          label: AppStrings.logout,
          onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
        ),
      ],
    );
  }
}
