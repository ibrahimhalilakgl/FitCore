// P-4.1, P-8.2 – S05 Profil ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/validators.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../providers/user/profile_controller.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_date_field.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/user_avatar.dart';
import 'trainer_profile_section.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(Routes.profile.title)),
      body: SafeArea(
        child: AsyncValueView<AppUser?>(
          value: ref.watch(currentUserProvider),
          onRetry: () => ref.invalidate(currentUserProvider),
          isEmpty: (user) => user == null,
          empty: const EmptyState(title: AppStrings.errorNotFound),
          // Anahtar, kayıt dışarıdan değiştiğinde formun yeniden kurulmasını
          // sağlar (ör. başka bir cihazdan yapılan güncelleme).
          builder: (user) =>
              ProfileForm(key: ValueKey(user!.updatedAt), user: user),
        ),
      ),
    );
  }
}

class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({super.key, required this.user});

  final AppUser user;

  static const String birthDateMessage = 'Geçerli bir doğum tarihi seçin.';

  /// Doğum tarihi isteğe bağlıdır; girildiyse bugünden önce olmalı ve yaş
  /// 13–100 arasında olmalıdır.
  static String? validateBirthDate(DateTime? value, {DateTime? today}) {
    if (value == null) return null;
    final now = today ?? DateTime.now();
    if (!value.isBefore(now)) return birthDateMessage;
    var age = now.year - value.year;
    final hadBirthday =
        now.month > value.month ||
        (now.month == value.month && now.day >= value.day);
    if (!hadBirthday) age--;
    return age < 13 || age > 100 ? birthDateMessage : null;
  }

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullName;
  late final TextEditingController _phone;
  late final TextEditingController _height;
  DateTime? _birthDate;
  Gender? _gender;
  bool _submitted = false;

  AppUser get _user => widget.user;

  @override
  void initState() {
    super.initState();
    _fullName = TextEditingController(text: _user.fullName);
    _phone = TextEditingController(text: _user.phone ?? '');
    _height = TextEditingController(text: _formatHeight(_user.heightCm));
    _birthDate = _user.birthDate;
    _gender = _user.gender;
    for (final controller in [_fullName, _phone, _height]) {
      controller.addListener(() => setState(() {}));
    }
  }

  static String _formatHeight(double? value) {
    if (value == null) return '';
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toString().replaceAll('.', ',');
  }

  /// "Kaydet" yalnızca bir alan değiştiğinde etkinleşir.
  bool get _isDirty =>
      _fullName.text.trim() != _user.fullName ||
      _phone.text.trim() != (_user.phone ?? '') ||
      _height.text.trim() != _formatHeight(_user.heightCm) ||
      _birthDate != _user.birthDate ||
      _gender != _user.gender;

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    final phone = _phone.text.trim();
    final height = _height.text.trim();
    final ok = await ref
        .read(profileControllerProvider.notifier)
        .save(
          user: _user,
          fullName: _fullName.text,
          phone: phone.isEmpty ? null : phone,
          birthDate: _birthDate,
          gender: _gender,
          heightCm: height.isEmpty ? null : Validators.parseDecimal(height),
        );
    if (ok && mounted) showAppMessage(context, 'Profiliniz güncellendi.');
  }

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _height.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(profileControllerProvider).isLoading;
    final gym = ref.watch(currentGymProvider).value;
    ref.listen(profileControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final today = DateTime.now();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.screen),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  UserAvatar(name: _user.fullName, radius: 32),
                  const SizedBox(width: Spacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _user.fullName,
                          style: theme.textTheme.titleLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _user.email,
                          style: theme.textTheme.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${_user.role.label} • ${gym?.name ?? 'Salona bağlı değil'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.xl),
              Form(
                key: _formKey,
                autovalidateMode: _submitted
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      label: 'Ad soyad',
                      controller: _fullName,
                      validator: Validators.fullName,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      enabled: !isSaving,
                    ),
                    const SizedBox(height: Spacing.lg),
                    AppTextField(
                      label: 'E-posta',
                      initialValue: _user.email,
                      enabled: false,
                    ),
                    const SizedBox(height: Spacing.lg),
                    AppTextField(
                      label: 'Telefon',
                      controller: _phone,
                      validator: Validators.phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      hintText: '5XXXXXXXXX',
                      isOptional: true,
                      enabled: !isSaving,
                    ),
                    const SizedBox(height: Spacing.lg),
                    AppDateField(
                      label: 'Doğum tarihi',
                      value: _birthDate,
                      firstDate: DateTime(today.year - 100),
                      lastDate: today,
                      validator: ProfileForm.validateBirthDate,
                      onChanged: (value) => setState(() => _birthDate = value),
                      isOptional: true,
                      enabled: !isSaving,
                    ),
                    const SizedBox(height: Spacing.lg),
                    AppDropdown<Gender>(
                      label: 'Cinsiyet',
                      value: _gender,
                      items: {
                        for (final gender in Gender.values)
                          gender: gender.label,
                      },
                      onChanged: (value) => setState(() => _gender = value),
                      isOptional: true,
                      enabled: !isSaving,
                    ),
                    const SizedBox(height: Spacing.lg),
                    AppTextField(
                      label: 'Boy (cm)',
                      controller: _height,
                      validator: (value) => Validators.numberRange(
                        value,
                        100,
                        250,
                        isRequired: false,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      isOptional: true,
                      enabled: !isSaving,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.xl),
              PrimaryButton(
                label: AppStrings.save,
                onPressed: _isDirty ? _save : null,
                isLoading: isSaving,
              ),
              // P-8.2: antrenörün üyelere görünen tanıtım bilgileri.
              PermissionGate(
                permission: Permissions.trainerProfileManageOwn,
                child: Padding(
                  padding: const EdgeInsets.only(top: Spacing.xl),
                  child: TrainerProfileSection(trainerId: _user.id),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
