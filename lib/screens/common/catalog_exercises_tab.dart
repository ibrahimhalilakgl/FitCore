// P-9.1, P-10.1 – S09 Katalog ekranının "Egzersizler" sekmesi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/errors/failure_mapper.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/enums.dart';
import '../../models/exercise.dart';
import '../../providers/user/user_providers.dart';
import '../../providers/workout/catalog_providers.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import 'catalog_list.dart';

/// Egzersizin kas grubu, ekipman ve zorluk özeti: "Göğüs • Halter • Orta".
String exerciseSummary(Exercise exercise) =>
    '${exercise.muscleGroup.label} • ${exercise.equipment.label} • '
    '${exercise.difficulty.label}';

class ExerciseCatalogTab extends ConsumerWidget {
  const ExerciseCatalogTab({super.key});

  static const String addLabel = 'Egzersiz ekle';

  static void _openForm(BuildContext context, [Exercise? exercise]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ExerciseFormSheet(exercise: exercise),
    );
  }

  static void _openDetail(
    BuildContext context,
    Exercise exercise, {
    required bool canEdit,
  }) {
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
                _openForm(context, exercise);
              }
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    final userGymId = ref.watch(
      currentUserProvider.select((user) => user.value?.gymId),
    );
    final catalog = ref.watch(exerciseCatalogProvider);
    final canAdd =
        CatalogRules.gymIdForNewRecord(
          permissions: permissions,
          userGymId: userGymId,
        ) !=
        null;
    // "Örnek kataloğu yükle": ortak kataloğu yöneten kullanıcıya, ortak
    // egzersiz kataloğu boşken gösterilir.
    final canSeed =
        permissions.contains(Permissions.catalogManageGlobal) &&
        (catalog.value?.every(
              (exercise) => exercise.gymId != AppConstants.globalGymId,
            ) ??
            false);

    return Stack(
      children: [
        CatalogList<Exercise, MuscleGroup>(
          items: catalog,
          onRetry: () => ref.invalidate(exerciseCatalogProvider),
          applyFilter: (all, search, group) => WorkoutUtils.filterExercises(
            all,
            search: search,
            muscleGroup: group,
          ),
          filterOptions: {
            for (final group in MuscleGroup.values) group: group.label,
          },
          searchHint: 'Egzersiz adına göre ara',
          emptyTitle: 'Katalogda egzersiz yok',
          emptyIcon: Icons.fitness_center,
          header: canSeed ? const CatalogSeedButton() : null,
          bottomPadding: 88,
          itemBuilder: (context, exercise) => ExerciseTile(
            exercise: exercise,
            onTap: () => _openDetail(
              context,
              exercise,
              canEdit: WorkoutUtils.canEdit(exercise, permissions, userGymId),
            ),
          ),
        ),
        if (canAdd)
          Positioned(
            right: Spacing.screen,
            bottom: Spacing.screen,
            child: FloatingActionButton.extended(
              heroTag: 'exercise-add',
              onPressed: () => _openForm(context),
              icon: const Icon(Icons.add),
              label: const Text(addLabel),
            ),
          ),
      ],
    );
  }
}

/// Katalog satırı: ad, kas grubu, ekipman, zorluk.
class ExerciseTile extends StatelessWidget {
  const ExerciseTile({super.key, required this.exercise, this.onTap});

  final Exercise exercise;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CatalogTile(
      title: exercise.name,
      subtitle: exerciseSummary(exercise),
      isGymOnly: exercise.gymId != AppConstants.globalGymId,
      isActive: exercise.isActive,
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
