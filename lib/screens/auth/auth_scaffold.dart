// P-3.5 – Giriş, kayıt ve şifre sıfırlama ekranlarının ortak iskeleti
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/spacing.dart';

/// Logo, başlık ve form için ortak düzen. Gövde kaydırılabilir olduğu için
/// klavye açıldığında alanlar görünür kalır; geniş ekranda form en fazla
/// 560 dp genişliğinde ve ortalanmıştır (docs/05, Bölüm 7).
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.showBackButton = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: showBackButton ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppLogo(),
                  const SizedBox(height: Spacing.xl),
                  Text(
                    title,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: Spacing.sm),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: Spacing.xl),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Uygulama logosu: simge ve ad.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.fitness_center,
          size: Spacing.xxl * 2,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: Spacing.sm),
        Text(AppStrings.appName, style: theme.textTheme.headlineMedium),
      ],
    );
  }
}

/// Denetleyicideki hatayı ekranın altında kısa mesaj olarak gösterir. Hata
/// her zaman bir [AppFailure]'dır ve kullanıcıya gösterilecek Türkçe mesajı
/// taşır; ekran Firebase hata kodlarını bilmez.
void showFailure(BuildContext context, Object error) {
  final message = error is AppFailure ? error.message : AppStrings.errorUnknown;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
