// P-8.2 – S05 Profil ekranının "Antrenör profili" bölümü
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/spacing.dart';
import '../../core/utils/slot_utils.dart';
import '../../models/enums.dart';
import '../../models/trainer_profile.dart';
import '../../providers/appointment/availability_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';

/// Antrenörün üyelere görünen tanıtım bilgileri. Yalnızca
/// `trainer_profile.manage_own` yetkisi olan kullanıcıya gösterilir.
class TrainerProfileSection extends ConsumerWidget {
  const TrainerProfileSection({super.key, required this.trainerId});

  final String trainerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(trainerProfileControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Antrenör profili'),
        const SizedBox(height: Spacing.sm),
        AsyncValueView<TrainerProfile?>(
          value: ref.watch(trainerProfileProvider(trainerId)),
          onRetry: () => ref.invalidate(trainerProfileProvider(trainerId)),
          isEmpty: (profile) => profile == null,
          empty: const Text('Antrenör profiliniz bulunamadı.'),
          // Form, profil ilk geldiğinde bir kez kurulur; yazılanlar kaybolmaz.
          builder: (profile) =>
              _TrainerProfileForm(key: ValueKey(profile!.id), profile: profile),
        ),
      ],
    );
  }
}

class _TrainerProfileForm extends ConsumerStatefulWidget {
  const _TrainerProfileForm({super.key, required this.profile});

  final TrainerProfile profile;

  @override
  ConsumerState<_TrainerProfileForm> createState() =>
      _TrainerProfileFormState();
}

class _TrainerProfileFormState extends ConsumerState<_TrainerProfileForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _bio = TextEditingController(
    text: widget.profile.bio ?? '',
  );
  late final TextEditingController _experience = TextEditingController(
    text: '${widget.profile.experienceYears}',
  );
  late final Set<Specialty> _specialties = {...widget.profile.specialties};
  late bool _isAccepting = widget.profile.isAcceptingClients;
  String? _specialtyError;

  @override
  void dispose() {
    _bio.dispose();
    _experience.dispose();
    super.dispose();
  }

  void _toggle(Specialty specialty, bool selected) {
    setState(() {
      if (!selected) {
        _specialties.remove(specialty);
        _specialtyError = null;
      } else if (_specialties.length >= AppointmentValidators.maxSpecialties) {
        // Altıncı seçim yapılmaz; neden gösterilir.
        _specialtyError = AppointmentValidators.specialtiesMessage;
      } else {
        _specialties.add(specialty);
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(trainerProfileControllerProvider.notifier)
        .save(
          bio: _bio.text,
          // Seçimler enum sırasıyla kaydedilir.
          specialties: [
            for (final specialty in Specialty.values)
              if (_specialties.contains(specialty)) specialty,
          ],
          experienceYears: int.parse(_experience.text.trim()),
          isAcceptingClients: _isAccepting,
        );
    if (ok && mounted) showAppMessage(context, 'Antrenör profili kaydedildi.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(trainerProfileControllerProvider).isLoading;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Tanıtım yazısı',
            controller: _bio,
            validator: AppointmentValidators.bio,
            maxLines: 4,
            isOptional: true,
            enabled: !isSaving,
          ),
          const SizedBox(height: Spacing.lg),
          Text('Uzmanlık alanları', style: theme.textTheme.titleSmall),
          const SizedBox(height: Spacing.sm),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.xs,
            children: [
              for (final specialty in Specialty.values)
                FilterChip(
                  label: Text(specialty.label),
                  selected: _specialties.contains(specialty),
                  onSelected: isSaving
                      ? null
                      : (selected) => _toggle(specialty, selected),
                ),
            ],
          ),
          if (_specialtyError != null)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Text(
                _specialtyError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          const SizedBox(height: Spacing.lg),
          AppTextField(
            label: 'Deneyim (yıl)',
            controller: _experience,
            validator: AppointmentValidators.experienceYears,
            keyboardType: TextInputType.number,
            enabled: !isSaving,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yeni öğrenci kabul ediyorum'),
            value: _isAccepting,
            onChanged: isSaving
                ? null
                : (value) => setState(() => _isAccepting = value),
          ),
          const SizedBox(height: Spacing.sm),
          PrimaryButton(
            label: 'Antrenör profilini kaydet',
            isLoading: isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
