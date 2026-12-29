// P-3.5 – S01 Açılış ekranı
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/spacing.dart';
import '../../providers/auth/auth_controller.dart';
import '../../providers/auth/auth_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import 'auth_scaffold.dart';

/// Oturum durumu ve kullanıcı kaydı yüklenene kadar gösterilir. Yükleme
/// bitince yönlendirici kullanıcıyı uygun ekrana götürür; bu ekran kendisi
/// yönlendirme yapmaz.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Kullanıcı kaydı bu sürede yüklenemezse hata ve "Yeniden dene" gösterilir.
  static const Duration loadTimeout = Duration(seconds: 10);

  /// Oturum var ama `users` kaydı yoksa kayıt bu süre beklendikten sonra
  /// yeniden oluşturulur; yeni kayıt olan kullanıcının kaydı o sırada zaten
  /// yazılıyor olabilir.
  static const Duration recreateDelay = Duration(seconds: 3);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timeoutTimer;
  Timer? _recreateTimer;
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    _startTimers();
  }

  void _startTimers() {
    _timeoutTimer?.cancel();
    _recreateTimer?.cancel();
    _timeoutTimer = Timer(SplashScreen.loadTimeout, () {
      if (mounted) setState(() => _timedOut = true);
    });
    _recreateTimer = Timer(SplashScreen.recreateDelay, _recreateIfMissing);
  }

  // BR-AUTH-05
  void _recreateIfMissing() {
    if (!mounted) return;
    final account = ref.read(authStateProvider).value;
    final record = ref.read(currentUserProvider);
    final isMissing =
        account != null && record.hasValue && record.value == null;
    if (isMissing) {
      ref.read(authControllerProvider.notifier).recreateMissingUserRecord();
    }
  }

  void _retry() {
    setState(() => _timedOut = false);
    ref.invalidate(authStateProvider);
    ref.invalidate(currentUserProvider);
    ref.invalidate(currentRoleProvider);
    _startTimers();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _recreateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userError = ref.watch(currentUserProvider).error;
    final isSignedIn = ref.watch(authStateProvider).value != null;
    final showError = _timedOut || userError != null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(),
                  const SizedBox(height: Spacing.xl),
                  if (!showError)
                    const CircularProgressIndicator()
                  else ...[
                    Icon(
                      Icons.cloud_off_outlined,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: Spacing.md),
                    Text(
                      userError is AppFailure
                          ? userError.message
                          : AppStrings.errorNetwork,
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: Spacing.lg),
                    PrimaryButton(label: AppStrings.retry, onPressed: _retry),
                    if (isSignedIn) ...[
                      const SizedBox(height: Spacing.sm),
                      SecondaryButton(
                        label: AppStrings.logout,
                        onPressed: () =>
                            ref.read(authControllerProvider.notifier).signOut(),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
