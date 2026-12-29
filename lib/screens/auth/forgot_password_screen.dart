// P-3.5 – S04 Şifre sıfırlama ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth/auth_controller.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/primary_button.dart';
import 'auth_scaffold.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  /// Adres kayıtlı olsun ya da olmasın gösterilen mesaj; adresin kayıtlı olup
  /// olmadığı belli edilmez.
  // BR-AUTH-04
  static const String sentMessage =
      'E-posta adresiniz kayıtlıysa sıfırlama bağlantısı gönderildi.';

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  bool _submitted = false;
  bool _sent = false;

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(authControllerProvider.notifier)
        .sendPasswordReset(_email.text);
    if (ok && mounted) setState(() => _sent = true);
  }

  void _backToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.login.path);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) showFailure(context, next.error!);
    });

    // Gönderimden sonra form yerine bilgi metni ve "Girişe dön" gösterilir.
    if (_sent) {
      return AuthScaffold(
        title: 'Şifre sıfırlama',
        showBackButton: true,
        children: [
          const InfoBanner(
            message: ForgotPasswordScreen.sentMessage,
            tone: StatusTone.positive,
            icon: Icons.mark_email_read_outlined,
          ),
          const SizedBox(height: Spacing.xl),
          PrimaryButton(label: 'Girişe dön', onPressed: _backToLogin),
        ],
      );
    }

    return AuthScaffold(
      title: 'Şifre sıfırlama',
      subtitle:
          'E-posta adresinizi yazın; size sıfırlama bağlantısı gönderelim.',
      showBackButton: true,
      children: [
        Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: AppTextField(
            label: 'E-posta',
            controller: _email,
            validator: Validators.email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _submit(),
            enabled: !isLoading,
          ),
        ),
        const SizedBox(height: Spacing.xl),
        PrimaryButton(
          label: 'Sıfırlama bağlantısı gönder',
          onPressed: _submit,
          isLoading: isLoading,
        ),
      ],
    );
  }
}
