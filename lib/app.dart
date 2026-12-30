// P-1.6, P-3.3, P-3.6, P-5.4 – Kök bileşen: tema, Türkçe yerelleştirme ve yönlendirici
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_colors.dart';
import 'providers/auth/auth_controller.dart';
import 'providers/auth/auth_providers.dart';
import 'providers/auth/theme_mode_controller.dart';
import 'providers/user/user_providers.dart';
import 'screens/auth/setup_screen.dart';

class YeniFitApp extends ConsumerWidget {
  const YeniFitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // P-3.6: hesabı pasifleştirilen kullanıcının oturumu kapatılır. Kullanıcı
    // kaydı canlı dinlendiği için bu, oturum açıkken pasifleştirilen
    // kullanıcıda da anında çalışır. Yönlendirici onu giriş ekranına götürür
    // ve neden orada gösterilir.
    // BR-AUTH-03
    ref.listen(currentUserProvider, (previous, next) {
      final user = next.value;
      if (user != null && !user.isActive) {
        ref.read(inactiveNoticeProvider.notifier).show();
        ref.read(authControllerProvider.notifier).signOut();
      }
    });

    // P-5.4: tohum renk, kullanıcının bağlı olduğu salonun tema rengidir; salon
    // yoksa varsayılan renk. Salon kaydı canlı dinlendiği için salon yöneticisi
    // rengi değiştirdiğinde uygulama, salonun bütün kullanıcılarında yeniden
    // giriş gerektirmeden yeniden renklenir (FR-GYM-07).
    final seed = ThemeColors.fromHex(
      ref.watch(currentGymProvider.select((gym) => gym.value?.themeColor)),
    );
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(seed),
      darkTheme: AppTheme.dark(seed),
      // P-3.6: kullanıcının Ayarlar ekranında seçtiği tema.
      themeMode: ref.watch(themeModeProvider),
      // Arayüz cihazın dilinden bağımsız olarak Türkçedir (NFR-06).
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // P-3.3: rotalar ve erişim denetimi core/router altındadır.
      routerConfig: ref.watch(appRouterProvider),
      // P-3.6: rol kayıtları yoksa uygulamanın yerine kurulum ekranı gösterilir.
      builder: (context, child) => SetupGate(child: child!),
    );
  }
}
