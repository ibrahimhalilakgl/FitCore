// P-5.4 – S30 Salon ayarları ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/gym_rules.dart';
import '../../core/utils/validators.dart';
import '../../models/gym.dart';
import '../../providers/gym/gym_settings_controller.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';

class GymSettingsScreen extends ConsumerWidget {
  const GymSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(gymSettingsControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    return AsyncValueView<Gym?>(
      value: ref.watch(currentGymProvider),
      onRetry: () => ref.invalidate(currentGymProvider),
      isEmpty: (gym) => gym == null,
      empty: Scaffold(
        appBar: AppBar(title: Text(Routes.gymSettings.title)),
        body: const EmptyState(
          icon: Icons.store_outlined,
          title: 'Bir salona bağlı değilsiniz',
        ),
      ),
      // Anahtar salonun kimliğidir: form, her canlı güncellemede değil yalnızca
      // salon değiştiğinde yeniden kurulur; yazılanlar kaybolmaz.
      builder: (gym) => GymSettingsForm(key: ValueKey(gym!.id), gym: gym),
    );
  }
}

class GymSettingsForm extends ConsumerStatefulWidget {
  const GymSettingsForm({super.key, required this.gym});

  final Gym gym;

  @override
  ConsumerState<GymSettingsForm> createState() => _GymSettingsFormState();
}

class _GymSettingsFormState extends ConsumerState<GymSettingsForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _capacity;
  late final TextEditingController _freezeDays;
  late final TextEditingController _cancelHours;
  late String? _city;
  late String _themeColor;
  late int _sessionDuration;
  late Map<String, DayHours> _hours;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final gym = widget.gym;
    final settings = gym.settings;
    _name = TextEditingController(text: gym.name);
    _description = TextEditingController(text: gym.description ?? '');
    _address = TextEditingController(text: gym.address);
    _phone = TextEditingController(text: gym.phone);
    _capacity = TextEditingController(text: '${settings.capacity}');
    _freezeDays = TextEditingController(text: '${settings.freezeMaxDays}');
    _cancelHours = TextEditingController(
      text: '${settings.appointmentCancelHours}',
    );
    _city = AppConstants.cities.contains(gym.city) ? gym.city : null;
    _themeColor = gym.themeColor;
    _sessionDuration =
        GymSettingsRules.sessionDurations.contains(
          settings.sessionDurationMinutes,
        )
        ? settings.sessionDurationMinutes
        : 60;
    // Eksik gün varsayılan saatlerle tamamlanır.
    _hours = {
      for (final day in DayHours.weekdays)
        day:
            gym.workingHours[day] ??
            const DayHours(
              open: AppConstants.defaultOpeningTime,
              close: AppConstants.defaultClosingTime,
              closed: false,
            ),
    };
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _description,
      _address,
      _phone,
      _capacity,
      _freezeDays,
      _cancelHours,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime(String day, {required bool isOpening}) async {
    final current = _hours[day]!;
    final minutes =
        GymSettingsRules.minutesOf(isOpening ? current.open : current.close) ??
        0;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    final text = GymSettingsRules.timeText(picked.hour, picked.minute);
    setState(() {
      _hours[day] = isOpening
          ? current.copyWith(open: text)
          : current.copyWith(close: text);
    });
  }

  /// "Kaydet" tüm bölümleri birlikte kaydeder.
  Future<void> _save() async {
    setState(() => _submitted = true);
    final fieldsValid = _formKey.currentState!.validate();
    if (!fieldsValid || GymSettingsRules.workingHoursError(_hours) != null) {
      return;
    }
    final gym = widget.gym;
    final updated = gym.copyWith(
      name: _name.text,
      city: _city,
      address: _address.text,
      phone: _phone.text,
      themeColor: _themeColor,
      workingHours: _hours,
      // Kural değişikliği geriye dönük uygulanmaz; mevcut randevular
      // değişmez (BR-GYM-10).
      settings: gym.settings.copyWith(
        capacity: int.parse(_capacity.text.trim()),
        freezeMaxDays: int.parse(_freezeDays.text.trim()),
        appointmentCancelHours: int.parse(_cancelHours.text.trim()),
        sessionDurationMinutes: _sessionDuration,
      ),
    );
    // Açıklama boşaltılabildiği için copyWith yerine doğrudan kurulur.
    final toSave = Gym(
      id: updated.id,
      name: updated.name,
      nameLower: updated.nameLower,
      ownerId: updated.ownerId,
      applicationId: updated.applicationId,
      description: _description.text.trim().isEmpty ? null : _description.text,
      city: updated.city,
      address: updated.address,
      phone: updated.phone,
      themeColor: updated.themeColor,
      workingHours: updated.workingHours,
      settings: updated.settings,
      currentOccupancy: updated.currentOccupancy,
      status: updated.status,
    );
    final ok = await ref
        .read(gymSettingsControllerProvider.notifier)
        .save(toSave);
    if (ok && mounted) showAppMessage(context, 'Salon ayarları kaydedildi.');
  }

  /// Yalnızca tam sayı kabul eden aralık doğrulaması.
  String? _intRange(String? value, int min, int max) {
    final error = Validators.numberRange(value, min, max);
    if (error != null) return error;
    return int.tryParse(value!.trim()) == null
        ? AppStrings.validationNumberRange('$min', '$max')
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(gymSettingsControllerProvider).isLoading;
    final brightness = Theme.of(context).brightness;
    final seed = ThemeColors.fromHex(_themeColor);
    final hoursError = _submitted
        ? GymSettingsRules.workingHoursError(_hours)
        : null;

    // Seçilen renk bu ekranda anında önizlenir (BR-GYM-08).
    return Theme(
      data: brightness == Brightness.dark
          ? AppTheme.dark(seed)
          : AppTheme.light(seed),
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            appBar: AppBar(title: Text(Routes.gymSettings.title)),
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Spacing.screen),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _submitted
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SectionHeader(title: 'Profil'),
                          const SizedBox(height: Spacing.sm),
                          AppTextField(
                            label: 'Salon adı',
                            controller: _name,
                            validator: GymValidators.gymName,
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.lg),
                          AppTextField(
                            label: 'Açıklama',
                            controller: _description,
                            validator: GymValidators.description,
                            maxLines: 3,
                            isOptional: true,
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.lg),
                          AppDropdown<String>(
                            label: 'Şehir',
                            value: _city,
                            items: {
                              for (final city in AppConstants.cities)
                                city: city,
                            },
                            validator: GymValidators.city,
                            onChanged: (value) => setState(() => _city = value),
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.lg),
                          AppTextField(
                            label: 'Adres',
                            controller: _address,
                            validator: GymValidators.address,
                            maxLines: 2,
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.lg),
                          AppTextField(
                            label: 'Telefon',
                            controller: _phone,
                            validator: GymValidators.phone,
                            keyboardType: TextInputType.phone,
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.xl),
                          const SectionHeader(title: 'Görünüm'),
                          const SizedBox(height: Spacing.sm),
                          Wrap(
                            spacing: Spacing.md,
                            runSpacing: Spacing.md,
                            children: [
                              for (final option in ThemeColors.presets)
                                Tooltip(
                                  message: option.name,
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: isSaving
                                        ? null
                                        : () => setState(
                                            () => _themeColor = option.hex,
                                          ),
                                    child: CircleAvatar(
                                      radius: Spacing.xl,
                                      backgroundColor: option.color,
                                      child: option.hex == _themeColor
                                          ? const Icon(
                                              Icons.check,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: Spacing.xl),
                          const SectionHeader(title: 'Çalışma saatleri'),
                          for (final day in DayHours.weekdays)
                            _DayRow(
                              label: GymHours.dayLabels[day]!,
                              hours: _hours[day]!,
                              enabled: !isSaving,
                              hasError:
                                  _submitted &&
                                  !GymSettingsRules.isValidDay(_hours[day]!),
                              onOpenTap: () => _pickTime(day, isOpening: true),
                              onCloseTap: () =>
                                  _pickTime(day, isOpening: false),
                              onClosedChanged: (closed) => setState(
                                () => _hours[day] = _hours[day]!.copyWith(
                                  closed: closed,
                                ),
                              ),
                            ),
                          if (hoursError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: Spacing.xs),
                              child: Text(
                                hoursError,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: Spacing.xl),
                          const SectionHeader(title: 'Kurallar'),
                          const SizedBox(height: Spacing.sm),
                          AppTextField(
                            label: 'Kapasite (kişi)',
                            controller: _capacity,
                            validator: (value) => _intRange(value, 1, 5000),
                            keyboardType: TextInputType.number,
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.lg),
                          AppTextField(
                            label: 'Dondurma hakkı (gün)',
                            controller: _freezeDays,
                            validator: (value) => _intRange(value, 0, 180),
                            keyboardType: TextInputType.number,
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.lg),
                          AppTextField(
                            label: 'Randevu iptal süresi (saat)',
                            controller: _cancelHours,
                            validator: (value) => _intRange(value, 0, 72),
                            keyboardType: TextInputType.number,
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.lg),
                          AppDropdown<int>(
                            label: 'Ders süresi',
                            value: _sessionDuration,
                            items: {
                              for (final minutes
                                  in GymSettingsRules.sessionDurations)
                                minutes: '$minutes dakika',
                            },
                            onChanged: (value) =>
                                setState(() => _sessionDuration = value ?? 60),
                            enabled: !isSaving,
                          ),
                          const SizedBox(height: Spacing.xl),
                          PrimaryButton(
                            label: AppStrings.save,
                            isLoading: isSaving,
                            onPressed: _save,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Bir günün satırı: gün adı, açılış ve kapanış saati, "kapalı" anahtarı.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.label,
    required this.hours,
    required this.enabled,
    required this.hasError,
    required this.onOpenTap,
    required this.onCloseTap,
    required this.onClosedChanged,
  });

  final String label;
  final DayHours hours;
  final bool enabled;
  final bool hasError;
  final VoidCallback onOpenTap;
  final VoidCallback onCloseTap;
  final ValueChanged<bool> onClosedChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = hasError ? theme.colorScheme.error : null;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (!hours.closed) ...[
          TextButton(
            onPressed: enabled ? onOpenTap : null,
            child: Text(hours.open),
          ),
          const Text('–'),
          TextButton(
            onPressed: enabled ? onCloseTap : null,
            child: Text(hours.close),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: Text('Kapalı', style: theme.textTheme.bodyMedium),
          ),
        Tooltip(
          message: 'Kapalı',
          child: Switch(
            value: hours.closed,
            onChanged: enabled ? onClosedChanged : null,
          ),
        ),
      ],
    );
  }
}
