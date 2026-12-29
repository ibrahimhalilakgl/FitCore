// P-3.5 – S02 Giriş ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth/auth_controller.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import 'auth_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _obscurePassword = true;
  // Doğrulama gönder düğmesine basıldığında başlar; sonra alan değiştikçe
  // yeniden doğrulanır (docs/05, Bölüm 6).
  bool _submitted = false;

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    // Başarılı girişte yönlendirici kullanıcıyı rolünün ana sayfasına götürür.
    await ref
        .read(authControllerProvider.notifier)
        .signIn(email: _email.text, password: _password.text);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) showFailure(context, next.error!);
    });

    return AuthScaffold(
      title: 'Giriş yap',
      children: [
        Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'E-posta',
                  controller: _email,
                  validator: Validators.email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  enabled: !isLoading,
                ),
                const SizedBox(height: Spacing.lg),
                AppTextField(
                  label: 'Şifre',
                  controller: _password,
                  validator: Validators.requiredField,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _submit(),
                  enabled: !isLoading,
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    tooltip: _obscurePassword
                        ? 'Şifreyi göster'
                        : 'Şifreyi gizle',
                  ),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: isLoading
                ? null
                : () => context.push(Routes.forgotPassword.path),
            child: const Text('Şifremi unuttum'),
          ),
        ),
        const SizedBox(height: Spacing.sm),
        PrimaryButton(
          label: 'Giriş yap',
          onPressed: _submit,
          isLoading: isLoading,
        ),
        const SizedBox(height: Spacing.sm),
        TextButton(
          onPressed: isLoading ? null : () => context.go(Routes.register.path),
          child: const Text('Hesabınız yok mu? Kayıt olun'),
        ),
      ],
    );
  }
}
