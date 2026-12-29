// P-3.6 – S07 Ayarlar ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../providers/auth/auth_controller.dart';
import '../../providers/auth/theme_mode_controller.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/section_header.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const Map<ThemeMode, String> themeLabels = {
    ThemeMode.system: 'Sistem',
    ThemeMode.light: 'Açık',
    ThemeMode.dark: 'Koyu',
  };

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.logout,
      message: 'Oturumunuz kapatılacak. Yeniden giriş yapmanız gerekecek.',
      confirmLabel: AppStrings.logout,
    );
    if (!confirmed) return;
    final ok = await ref.read(authControllerProvider.notifier).signOut();
    // Gezinme geçmişi temizlenir; geri tuşuyla korumalı ekrana dönülemez.
    if (ok && context.mounted) context.go(Routes.login.path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isSigningOut = ref.watch(authControllerProvider).isLoading;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(Routes.settings.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.screen),
          children: [
            const SectionHeader(title: 'Görünüm'),
            const SizedBox(height: Spacing.sm),
            SegmentedButton<ThemeMode>(
              segments: [
                for (final entry in themeLabels.entries)
                  ButtonSegment(value: entry.key, label: Text(entry.value)),
              ],
              selected: {themeMode},
              onSelectionChanged: (selection) =>
                  ref.read(themeModeProvider.notifier).select(selection.first),
            ),
            const SizedBox(height: Spacing.xl),
            const SectionHeader(title: 'Hesap'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.logout, color: theme.colorScheme.error),
              title: const Text(AppStrings.logout),
              enabled: !isSigningOut,
              onTap: () => _signOut(context, ref),
            ),
            const SizedBox(height: Spacing.lg),
            const SectionHeader(title: 'Hakkında'),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.info_outline),
              title: Text(AppStrings.appName),
              subtitle: Text('Sürüm ${AppConstants.appVersion}'),
            ),
          ],
        ),
      ),
    );
  }
}
