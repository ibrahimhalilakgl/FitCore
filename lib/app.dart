// P-1.6, P-3.3 – Kök bileşen: tema, Türkçe yerelleştirme ve yönlendirici
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_colors.dart';

class YeniFitApp extends ConsumerWidget {
  const YeniFitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      // P-3.3: rotalar ve erişim denetimi core/router altındadır.
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
