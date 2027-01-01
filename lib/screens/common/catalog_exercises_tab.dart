// P-9.1 – S09 Katalog ekranının "Egzersizler" sekmesi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/errors/failure_mapper.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/enums.dart';
import '../../models/exercise.dart';
import '../../providers/user/user_providers.dart';
import '../../providers/workout/catalog_providers.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_chips_bar.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/search_field.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';

/// Egzersizin kas grubu, ekipman ve zorluk özeti: "Göğüs • Halter • Orta".
String exerciseSummary(Exercise exercise) =>
    '${exercise.muscleGroup.label} • ${exercise.equipment.label} • '
    '${exercise.difficulty.label}';

class ExerciseCatalogTab extends ConsumerStatefulWidget {
  const ExerciseCatalogTab({super.key});

  static const String addLabel = 'Egzersiz ekle';
  static const String seedLabel = 'Örnek kataloğu yükle';
  static const String gymOnlyLabel = 'Salona özel';
  static const String passiveLabel = 'Pasif';

  @override
  ConsumerState<ExerciseCatalogTab> createState() => _ExerciseCatalogTabState();
}

class _ExerciseCatalogTabState extends ConsumerState<ExerciseCatalogTab> {
  String _search = '';

  /// Seçili kas grubu; null "Tümü" demektir.
  MuscleGroup? _muscleGroup;

  void _openForm([Exercise? exercise]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ExerciseFormSheet(exercise: exercise),
    );
  }

  void _openDetail(Exercise exercise, {required bool canEdit}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => ExerciseDetailSheet(
        exercise: exercise,
        // Düzenleme düğmesi yalnızca düzenleme yetkisi olan kayıtta görünür.
        onEdit: canEdit
            ? () {
                Navigator.of(sheetContext).pop();
                _openForm(exercise);
              }
            : null,
      ),
    );
  }

  Future<void> _seed() async {
    final ok = await ref
        .read(exerciseCatalogControllerProvider.notifier)
        .seedSampleCatalog();
    if (ok && mounted) showAppMessage(context, 'Örnek katalog yüklendi.');
  }

  @override
  Widget build(BuildContext context) {
    final permissions = ref.watch(permissionsProvider);
    final userGymId = ref.watch(
      currentUserProvider.select((user) => user.value?.gymId),
    );
    final catalog = ref.watch(exerciseCatalogProvider);
    final isBusy = ref.watch(exerciseCatalogControllerProvider).isLoading;
    ref.listen(exerciseCatalogControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final filtered = catalog.whenData(
      (all) => WorkoutUtils.filterExercises(
        all,
        search: _search,
        muscleGroup: _muscleGroup,
      ),
    );
    final isNarrowed = _search.isNotEmpty || _muscleGroup != null;
    final canAdd =
        CatalogRules.gymIdForNewRecord(
          permissions: permissions,
          userGymId: userGymId,
        ) !=
        null;
    // "Örnek kataloğu yükle": ortak kataloğu yöneten kullanıcıya, ortak
    // katalog boşken gösterilir.
    final canSeed =
        permissions.contains(Permissions.catalogManageGlobal) &&
        (catalog.value?.every(
              (exercise) => exercise.gymId != AppConstants.globalGymId,
            ) ??
            false);

    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.screen,
                Spacing.sm,
                Spacing.screen,
                Spacing.sm,
              ),
              child: SearchField(
                hintText: 'Egzersiz adına göre ara',
                onChanged: (value) => setState(() => _search = value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: Spacing.screen,
                bottom: Spacing.sm,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilterChipsBar<MuscleGroup?>(
                  options: {
                    null: 'Tümü',
                    for (final group in MuscleGroup.values) group: group.label,
                  },
                  selected: _muscleGroup,
                  onSelected: (value) => setState(() => _muscleGroup = value),
                ),
              ),
            ),
            if (canSeed)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Spacing.screen,
                  0,
                  Spacing.screen,
                  Spacing.sm,
                ),
                child: SecondaryButton(
                  label: ExerciseCatalogTab.seedLabel,
                  icon: Icons.cloud_download_outlined,
                  isLoading: isBusy,
                  onPressed: _seed,
                ),
              ),
            Expanded(
              child: AsyncValueView<List<Exercise>>(
                value: filtered,
                onRetry: () => ref.invalidate(exerciseCatalogProvider),
                isEmpty: (items) => items.isEmpty,
                empty: EmptyState(
                  icon: isNarrowed ? Icons.search_off : Icons.fitness_center,
                  title: isNarrowed
                      ? AppStrings.noSearchResults
                      : 'Katalogda egzersiz yok',
                ),
                builder: (items) => ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final exercise = items[index];
                    return ExerciseTile(
                      exercise: exercise,
                      onTap: () => _openDetail(
                        exercise,
                        canEdit: WorkoutUtils.canEdit(
                          exercise,
                          permissions,
                          userGymId,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
        if (canAdd)
          Positioned(
            right: Spacing.screen,
            bottom: Spacing.screen,
            child: FloatingActionButton.extended(
              heroTag: 'exercise-add',
              onPressed: _openForm,
              icon: const Icon(Icons.add),
              label: const Text(ExerciseCatalogTab.addLabel),
            ),
          ),
      ],
    );
  }
}

/// Katalog satırı: ad, kas grubu, ekipman, zorluk; salona özel kayıtta
/// "Salona özel", pasif kayıtta "Pasif" etiketi.
class ExerciseTile extends StatelessWidget {
  const ExerciseTile({super.key, required this.exercise, this.onTap});

  final Exercise exercise;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isGymOnly = exercise.gymId != AppConstants.globalGymId;
    return ListTile(
      title: Text(exercise.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(exerciseSummary(exercise)),
          if (isGymOnly || !exercise.isActive)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Wrap(
                spacing: Spacing.sm,
                children: [
                  if (isGymOnly)
                    const StatusChip(
                      label: ExerciseCatalogTab.gymOnlyLabel,
                      tone: StatusTone.info,
                    ),
                  if (!exercise.isActive)
                    const StatusChip(
                      label: ExerciseCatalogTab.passiveLabel,
                      tone: StatusTone.neutral,
                    ),
                ],
              ),
            ),
        ],
      ),
      onTap: onTap,
    );
  }
}

/// Egzersiz ayrıntısı: açıklama ve varsa video bağlantısı.
class ExerciseDetailSheet extends StatelessWidget {
  const ExerciseDetailSheet({super.key, required this.exercise, this.onEdit});

  final Exercise exercise;

  /// Verilirse "Düzenle" düğmesi gösterilir.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = exercise.description;
    final videoUrl = exercise.videoUrl;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(exercise.name, style: theme.textTheme.titleLarge),
            const SizedBox(height: Spacing.xs),
            Text(exerciseSummary(exercise), style: theme.textTheme.bodyMedium),
            const SizedBox(height: Spacing.lg),
            Text(description ?? 'Açıklama eklenmemiş.'),
            if (videoUrl != null) ...[
              const SizedBox(height: Spacing.lg),
              Text('Video bağlantısı', style: theme.textTheme.titleSmall),
              SelectableText(videoUrl),
            ],
            if (onEdit != null) ...[
              const SizedBox(height: Spacing.xl),
              SecondaryButton(
                label: 'Düzenle',
                icon: Icons.edit_outlined,
                onPressed: onEdit,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Egzersiz ekleme ve düzenleme alt sayfası.
class ExerciseFormSheet extends ConsumerStatefulWidget {
  const ExerciseFormSheet({super.key, this.exercise});

  /// Düzenlenen egzersiz; yeni kayıtta null.
  final Exercise? exercise;

  @override
  ConsumerState<ExerciseFormSheet> createState() => _ExerciseFormSheetState();
}

class _ExerciseFormSheetState extends ConsumerState<ExerciseFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.exercise?.name ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.exercise?.description ?? '',
  );
  late final TextEditingController _videoUrl = TextEditingController(
    text: widget.exercise?.videoUrl ?? '',
  );
  late MuscleGroup? _muscleGroup = widget.exercise?.muscleGroup;
  late Equipment? _equipment = widget.exercise?.equipment;
  late Difficulty? _difficulty = widget.exercise?.difficulty;
  late bool _isActive = widget.exercise?.isActive ?? true;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _videoUrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.exercise;
    final ok = await ref
        .read(exerciseCatalogControllerProvider.notifier)
        .save(
          Exercise(
            id: existing?.id ?? '',
            // Yeni kayıtta katalog (ortak ya da salon) denetleyicide belirlenir.
            gymId: existing?.gymId ?? '',
            name: _name.text,
            nameLower: '',
            muscleGroup: _muscleGroup!,
            equipment: _equipment!,
            difficulty: _difficulty!,
            description: _description.text,
            videoUrl: _videoUrl.text,
            isActive: _isActive,
            createdBy: existing?.createdBy ?? '',
          ),
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Egzersiz kaydedildi.');
    } else {
      final error = ref.read(exerciseCatalogControllerProvider).error;
      setState(() => _error = mapFailure(error ?? '').message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(exerciseCatalogControllerProvider).isLoading;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.exercise == null
                    ? ExerciseCatalogTab.addLabel
                    : 'Egzersizi düzenle',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Egzersiz adı',
                controller: _name,
                validator: WorkoutValidators.exerciseName,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppDropdown<MuscleGroup>(
                label: 'Kas grubu',
                value: _muscleGroup,
                items: {
                  for (final item in MuscleGroup.values) item: item.label,
                },
                validator: WorkoutValidators.requiredChoice,
                onChanged: (value) => setState(() => _muscleGroup = value),
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppDropdown<Equipment>(
                label: 'Ekipman',
                value: _equipment,
                items: {for (final item in Equipment.values) item: item.label},
                validator: WorkoutValidators.requiredChoice,
                onChanged: (value) => setState(() => _equipment = value),
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppDropdown<Difficulty>(
                label: 'Zorluk',
                value: _difficulty,
                items: {for (final item in Difficulty.values) item: item.label},
                validator: WorkoutValidators.requiredChoice,
                onChanged: (value) => setState(() => _difficulty = value),
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Açıklama',
                controller: _description,
                validator: WorkoutValidators.description,
                maxLines: 3,
                isOptional: true,
                enabled: !isSaving,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Video bağlantısı',
                controller: _videoUrl,
                validator: WorkoutValidators.videoUrl,
                keyboardType: TextInputType.url,
                isOptional: true,
                enabled: !isSaving,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Etkin'),
                subtitle: const Text(
                  'Pasif egzersiz yeni program satırında seçilemez.',
                ),
                value: _isActive,
                onChanged: isSaving
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Spacing.sm),
                  child: Text(
                    _error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: Spacing.sm),
              PrimaryButton(
                label: AppStrings.save,
                isLoading: isSaving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
