// P-1.6 – Kök bileşen: tema, Türkçe yerelleştirme ve yönlendirici
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/spacing.dart';
import 'core/theme/theme_colors.dart';

/// Geçici yönlendirici: yalnızca açılış ekranını içerir. Gerçek rotalar ve
/// erişim denetimi P-3.3'te `core/router/` altında yazılır.
final GoRouter _temporaryRouter = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const _TemporarySplash()),
  ],
);

class YeniFitApp extends StatelessWidget {
  const YeniFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Salon teması bağlanana kadar varsayılan tema rengi (turuncu) kullanılır.
    final seed = ThemeColors.defaultOption.color;
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(seed),
      darkTheme: AppTheme.dark(seed),
      // Arayüz cihazın dilinden bağımsız olarak Türkçedir (NFR-06).
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _temporaryRouter,
    );
  }
}

/// Geçici açılış ekranı: logo ve ilerleme göstergesi. Asıl açılış ekranı
/// (S01) P-3.5'te yazılır.
class _TemporarySplash extends StatelessWidget {
  const _TemporarySplash();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.fitness_center,
                size: Spacing.xxl * 2,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: Spacing.lg),
              Text(AppStrings.appName, style: theme.textTheme.headlineMedium),
              const SizedBox(height: Spacing.xl),
              const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
