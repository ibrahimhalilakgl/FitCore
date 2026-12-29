// P-3.5 – S03 Kayıt ekranı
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

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _submitted = false;

  Future<void> _submit() async {
    setState(() => _submitted = true);
    // Doğrulama geçmezse istek gönderilmez; her alanın altında kendi mesajı
    // görünür.
    if (!_formKey.currentState!.validate()) return;
    // Başarılı kayıtta yönlendirici kullanıcıyı üye ana sayfasına götürür.
    await ref
        .read(authControllerProvider.notifier)
        .register(
          fullName: _fullName.text,
          email: _email.text,
          password: _password.text,
        );
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) showFailure(context, next.error!);
    });

    return AuthScaffold(
      title: 'Kayıt ol',
      subtitle: 'Hesabınızı oluşturun; salonunuzu sonra seçebilirsiniz.',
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
                  label: 'Ad soyad',
                  controller: _fullName,
                  validator: Validators.fullName,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  enabled: !isLoading,
                ),
                const SizedBox(height: Spacing.lg),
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
                  validator: Validators.password,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !isLoading,
                ),
                const SizedBox(height: Spacing.lg),
                AppTextField(
                  label: 'Şifre tekrar',
                  controller: _confirm,
                  validator: (value) =>
                      Validators.confirmPassword(value, _password.text),
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  enabled: !isLoading,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Spacing.xl),
        PrimaryButton(
          label: 'Kayıt ol',
          onPressed: _submit,
          isLoading: isLoading,
        ),
        const SizedBox(height: Spacing.sm),
        TextButton(
          onPressed: isLoading ? null : () => context.go(Routes.login.path),
          child: const Text('Zaten hesabınız var mı? Giriş yapın'),
        ),
      ],
    );
  }
}
