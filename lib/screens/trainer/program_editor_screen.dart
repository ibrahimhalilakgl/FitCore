// P-9.3 – S27 Program düzenleyici ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/enums.dart';
import '../../models/exercise.dart';
import '../../models/program_exercise.dart';
import '../../models/trainer_client.dart';
import '../../models/workout_program.dart';
import '../../providers/appointment/client_providers.dart';
import '../../providers/workout/catalog_providers.dart';
import '../../providers/workout/program_providers.dart';
import '../../widgets/app_date_field.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_chips_bar.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/search_field.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';
import '../common/catalog_exercises_tab.dart' show ExerciseTile;
import 'client_programs_tab.dart' show programStatusTone;

/// Satırın set, tekrar, dinlenme ve ağırlık özeti:
/// "3 × 8-12 • 90 sn dinlenme • 42,5 kg".
String programRowSummary(ProgramExercise row) {
  final weight = row.weightKg;
  final weightText = weight == null
      ? ''
      : ' • ${weight == weight.roundToDouble() ? weight.round() : weight.toString().replaceAll('.', ',')} kg';
  return '${row.sets} × ${row.reps} • ${row.restSeconds} sn dinlenme$weightText';
}

class ProgramEditorScreen extends ConsumerStatefulWidget {
  const ProgramEditorScreen({
    super.key,
    required this.memberId,
    required this.programId,
  });

  final String memberId;

  /// Düzenlenen programın kimliği; yeni program için "new".
  final String programId;

  static const String notClientMessage = 'Bu üye artık öğrenciniz değil.';
  static const String publishLabel = 'Yayınla';
  static const String archiveLabel = 'Arşivle';

  @override
  ConsumerState<ProgramEditorScreen> createState() =>
      _ProgramEditorScreenState();
}

class _ProgramEditorScreenState extends ConsumerState<ProgramEditorScreen> {
  /// Program henüz kaydedilmediyse null. İlk "Kaydet"ten sonra oluşan
  /// programın kimliğini alır; ekran o programla çalışmaya devam eder.
  late String? _programId = widget.programId == AppConstants.newRecordId
      ? null
      : widget.programId;

  Future<void> _publish(WorkoutProgram program, bool canPublish) async {
    // BR-WRK-06: boş günü olan program yayınlanamaz.
    if (!canPublish) {
      showAppMessage(context, WorkoutUtils.publishBlockedMessage);
      return;
    }
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Programı yayınla',
      message:
          '${program.memberName} programı görecek ve bildirim alacak. Üyenin '
          'etkin bir programı varsa arşivlenecek.',
      confirmLabel: ProgramEditorScreen.publishLabel,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(programEditorControllerProvider.notifier)
        .publish(program.id);
    if (ok && mounted) showAppMessage(context, 'Program yayınlandı.');
  }

  Future<void> _archive(WorkoutProgram program) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Programı arşivle',
      message:
          'Arşivlenen program üyenin etkin programı olmaktan çıkar ve artık '
          'değiştirilemez.',
      confirmLabel: ProgramEditorScreen.archiveLabel,
      isDestructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(programEditorControllerProvider.notifier)
        .archive(program.id);
    if (ok && mounted) showAppMessage(context, 'Program arşivlendi.');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(programEditorControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final link = ref.watch(clientLinkProvider(widget.memberId));
    final programId = _programId;
    final program = programId == null
        ? null
        : ref.watch(programProvider(programId)).value;
    final rows = programId == null
        ? const <ProgramExercise>[]
        : ref
                  .watch(
                    programRowsProvider((
                      programId: programId,
                      memberId: widget.memberId,
                    )),
                  )
                  .value ??
              const <ProgramExercise>[];
    final isBusy = ref.watch(programEditorControllerProvider).isLoading;
    final isClient = link.value?.status == ClientStatus.active;

    return Scaffold(
      appBar: AppBar(title: Text(Routes.programEditor.title)),
      // Alt çubuk duruma göre: taslakta "Yayınla", etkin programda "Arşivle".
      bottomNavigationBar: !isClient || program == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(Spacing.screen),
                child: switch (program.status) {
                  ProgramStatus.draft => PrimaryButton(
                    label: ProgramEditorScreen.publishLabel,
                    icon: Icons.publish_outlined,
                    isLoading: isBusy,
                    onPressed: () => _publish(
                      program,
                      WorkoutUtils.canPublish(program, rows),
                    ),
                  ),
                  ProgramStatus.active => SecondaryButton(
                    label: ProgramEditorScreen.archiveLabel,
                    icon: Icons.archive_outlined,
                    isLoading: isBusy,
                    onPressed: () => _archive(program),
                  ),
                  ProgramStatus.archived => const InfoBanner(
                    message: 'Bu program arşivlendi; değiştirilemez.',
                  ),
                },
              ),
            ),
      body: SafeArea(
        child: AsyncValueView<TrainerClient?>(
          value: link,
          onRetry: () => ref.invalidate(clientLinkProvider(widget.memberId)),
          // BR-WRK-13: ilişki sonlandıysa antrenör programı göremez.
          isEmpty: (client) =>
              client == null || client.status != ClientStatus.active,
          empty: const EmptyState(
            icon: Icons.person_off_outlined,
            title: ProgramEditorScreen.notClientMessage,
          ),
          builder: (client) {
            if (programId == null) {
              return _EditorBody(
                client: client!,
                program: null,
                rows: const [],
                onCreated: (id) => setState(() => _programId = id),
              );
            }
            return AsyncValueView<WorkoutProgram?>(
              value: ref.watch(programProvider(programId)),
              onRetry: () => ref.invalidate(programProvider(programId)),
              isEmpty: (item) => item == null,
              empty: const EmptyState(
                icon: Icons.fitness_center,
                title: AppStrings.errorNotFound,
              ),
              builder: (item) => _EditorBody(
                client: client!,
                program: item,
                rows: rows,
                onCreated: (_) {},
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EditorBody extends StatelessWidget {
  const _EditorBody({
    required this.client,
    required this.program,
    required this.rows,
    required this.onCreated,
  });

  final TrainerClient client;
  final WorkoutProgram? program;
  final List<ProgramExercise> rows;
  final ValueChanged<String> onCreated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final program = this.program;
    final readOnly = program?.status == ProgramStatus.archived;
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
                  Expanded(
                    child: Text(
                      client.memberName,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (program != null)
                    StatusChip(
                      label: program.status.label,
                      tone: programStatusTone(program.status),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
              ProgramHeaderForm(
                // Form program oluştuğunda bir kez yeniden kurulur; sonraki
                // canlı güncellemelerde yazılanlar kaybolmaz.
                key: ValueKey(program?.id ?? 'new'),
                client: client,
                program: program,
                rows: rows,
                readOnly: readOnly,
                onCreated: onCreated,
              ),
              const SizedBox(height: Spacing.xl),
              if (program == null)
                const InfoBanner(
                  message:
                      'Egzersiz ekleyebilmek için önce programı kaydedin. '
                      'Program taslak olarak oluşur; yayınlayana kadar üye '
                      'görmez.',
                )
              else
                ProgramDaysSection(
                  program: program,
                  rows: rows,
                  readOnly: readOnly,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Başlık bölümü: başlık, hedef, haftalık gün sayısı, tarihler, açıklama.
class ProgramHeaderForm extends ConsumerStatefulWidget {
  const ProgramHeaderForm({
    super.key,
    required this.client,
    required this.program,
    required this.rows,
    required this.readOnly,
    required this.onCreated,
  });

  final TrainerClient client;

  /// Düzenlenen program; yeni programda null.
  final WorkoutProgram? program;
  final List<ProgramExercise> rows;
  final bool readOnly;

  /// Program ilk kez kaydedildiğinde oluşan kimlikle çağrılır.
  final ValueChanged<String> onCreated;

  @override
  ConsumerState<ProgramHeaderForm> createState() => _ProgramHeaderFormState();
}

class _ProgramHeaderFormState extends ConsumerState<ProgramHeaderForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.program?.title ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.program?.description ?? '',
  );
  late ProgramGoal? _goal = widget.program?.goal;
  late int _daysPerWeek = widget.program?.daysPerWeek ?? 3;
  late DateTime _startDate =
      widget.program?.startDate ?? MembershipUtils.startOfDay(DateTime.now());
  late DateTime? _endDate = widget.program?.endDate;
  bool _submitted = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    final controller = ref.read(programEditorControllerProvider.notifier);
    final program = widget.program;
    if (program == null) {
      final id = await controller.create(
        memberId: widget.client.memberId,
        memberName: widget.client.memberName,
        title: _title.text,
        goal: _goal!,
        daysPerWeek: _daysPerWeek,
        startDate: _startDate,
        endDate: _endDate,
        description: _description.text,
      );
      if (id != null && mounted) {
        showAppMessage(context, 'Program taslak olarak kaydedildi.');
        widget.onCreated(id);
      }
      return;
    }
    // BR-WRK-08: gün sayısı azalıyorsa kaldırılan günlerin satırları onaydan
    // sonra silinir.
    final removed = widget.rows
        .where((row) => row.dayNumber > _daysPerWeek)
        .length;
    if (removed > 0) {
      final confirmed = await ConfirmDialog.show(
        context,
        title: 'Gün sayısını azalt',
        message:
            'Gün ${_daysPerWeek + 1} ve sonrasındaki $removed egzersiz satırı '
            'silinecek.',
        confirmLabel: 'Azalt ve sil',
        isDestructive: true,
      );
      if (!confirmed) return;
    }
    final ok = await controller.updateHeader(
      programId: program.id,
      title: _title.text,
      goal: _goal!,
      daysPerWeek: _daysPerWeek,
      startDate: _startDate,
      endDate: _endDate,
      description: _description.text,
    );
    if (ok && mounted) showAppMessage(context, 'Program kaydedildi.');
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(programEditorControllerProvider).isLoading;
    final enabled = !isSaving && !widget.readOnly;
    final today = MembershipUtils.startOfDay(DateTime.now());
    return Form(
      key: _formKey,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Program başlığı',
            controller: _title,
            validator: WorkoutValidators.programTitle,
            enabled: enabled,
          ),
          const SizedBox(height: Spacing.lg),
          AppDropdown<ProgramGoal>(
            label: 'Hedef',
            value: _goal,
            items: {for (final goal in ProgramGoal.values) goal: goal.label},
            validator: WorkoutValidators.requiredChoice,
            onChanged: (value) => setState(() => _goal = value),
            enabled: enabled,
          ),
          const SizedBox(height: Spacing.lg),
          AppDropdown<int>(
            label: 'Haftalık gün sayısı',
            value: _daysPerWeek,
            items: {for (var days = 1; days <= 7; days++) days: '$days gün'},
            onChanged: (value) => setState(() => _daysPerWeek = value ?? 3),
            enabled: enabled,
          ),
          const SizedBox(height: Spacing.lg),
          AppDateField(
            label: 'Başlangıç tarihi',
            value: _startDate,
            firstDate: DateTime(today.year - 1, today.month, today.day),
            lastDate: DateTime(today.year + 2, today.month, today.day),
            onChanged: (value) => setState(() => _startDate = value),
            enabled: enabled,
          ),
          const SizedBox(height: Spacing.lg),
          AppDateField(
            label: 'Bitiş tarihi',
            value: _endDate,
            firstDate: DateTime(today.year - 1, today.month, today.day),
            lastDate: DateTime(today.year + 3, today.month, today.day),
            validator: (value) => WorkoutValidators.endDate(value, _startDate),
            onChanged: (value) => setState(() => _endDate = value),
            isOptional: true,
            enabled: enabled,
          ),
          const SizedBox(height: Spacing.lg),
          AppTextField(
            label: 'Açıklama',
            controller: _description,
            validator: WorkoutValidators.description,
            maxLines: 3,
            isOptional: true,
            enabled: enabled,
          ),
          if (!widget.readOnly) ...[
            const SizedBox(height: Spacing.lg),
            SecondaryButton(
              label: AppStrings.save,
              icon: Icons.save_outlined,
              isLoading: isSaving,
              onPressed: _save,
            ),
          ],
        ],
      ),
    );
  }
}

/// Günler ve seçilen günün egzersiz satırları.
class ProgramDaysSection extends ConsumerStatefulWidget {
  const ProgramDaysSection({
    super.key,
    required this.program,
    required this.rows,
    required this.readOnly,
  });

  final WorkoutProgram program;
  final List<ProgramExercise> rows;
  final bool readOnly;

  static const String addLabel = 'Egzersiz ekle';

  @override
  ConsumerState<ProgramDaysSection> createState() => _ProgramDaysSectionState();
}

class _ProgramDaysSectionState extends ConsumerState<ProgramDaysSection> {
  int _day = 1;

  /// Henüz satırı olmayan günler için yazılan başlıklar. Gün başlığı
  /// satırlarda tutulduğu için ilk satır eklenene kadar burada bekler.
  final Map<int, String> _draftTitles = {};
  String? _titleError;

  String _titleFor(int day) =>
      _draftTitles[day] ?? WorkoutUtils.dayTitleOf(widget.rows, day) ?? '';

  Future<void> _saveTitle(String savedTitle) async {
    final text = _titleFor(_day).trim();
    final error = WorkoutValidators.dayTitle(text);
    setState(() => _titleError = error);
    if (error != null || text == savedTitle) return;
    final ok = await ref
        .read(programEditorControllerProvider.notifier)
        .renameDay(
          programId: widget.program.id,
          dayNumber: _day,
          dayTitle: text,
        );
    if (ok && mounted) {
      setState(() => _draftTitles.remove(_day));
      showAppMessage(context, 'Gün başlığı kaydedildi.');
    }
  }

  Future<void> _addExercise() async {
    final title = _titleFor(_day).trim();
    final error = WorkoutValidators.dayTitle(title);
    setState(() => _titleError = error);
    if (error != null) return;
    final exercise = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const ExercisePickerSheet(),
    );
    if (exercise == null || !mounted) return;
    final input = await showModalBottomSheet<ProgramRowInput>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ProgramRowSheet(exerciseName: exercise.name),
    );
    if (input == null) return;
    final ok = await ref
        .read(programEditorControllerProvider.notifier)
        .addRow(
          programId: widget.program.id,
          dayNumber: _day,
          dayTitle: title,
          exercise: exercise,
          sets: input.sets,
          reps: input.reps,
          restSeconds: input.restSeconds,
          weightKg: input.weightKg,
          note: input.note,
        );
    if (ok && mounted) setState(() => _draftTitles.remove(_day));
  }

  Future<void> _editRow(ProgramExercise row) async {
    final input = await showModalBottomSheet<ProgramRowInput>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ProgramRowSheet(exerciseName: row.exerciseName, row: row),
    );
    if (input == null) return;
    await ref
        .read(programEditorControllerProvider.notifier)
        .updateRow(
          row: row,
          sets: input.sets,
          reps: input.reps,
          restSeconds: input.restSeconds,
          weightKg: input.weightKg,
          note: input.note,
        );
  }

  Future<void> _deleteRow(ProgramExercise row) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Egzersizi çıkar',
      message: '${row.exerciseName} bu günden çıkarılacak.',
      confirmLabel: 'Çıkar',
      isDestructive: true,
    );
    if (!confirmed) return;
    await ref.read(programEditorControllerProvider.notifier).deleteRow(row);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final program = widget.program;
    final isBusy = ref.watch(programEditorControllerProvider).isLoading;
    final enabled = !isBusy && !widget.readOnly;
    // Gün sayısı azaltıldıysa seçili gün aralıkta kalmalı.
    final day = _day > program.daysPerWeek ? 1 : _day;
    final dayRows = WorkoutUtils.rowsOfDay(widget.rows, day);
    final savedTitle = WorkoutUtils.dayTitleOf(widget.rows, day) ?? '';
    final currentTitle = _titleFor(day);
    final controller = ref.read(programEditorControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Günler'),
        const SizedBox(height: Spacing.sm),
        FilterChipsBar<int>(
          options: {
            for (var number = 1; number <= program.daysPerWeek; number++)
              number: 'Gün $number',
          },
          selected: day,
          onSelected: (value) => setState(() {
            _day = value;
            _titleError = null;
          }),
        ),
        const SizedBox(height: Spacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                // Gün ya da kayıtlı başlık değişince alan yeniden kurulur.
                key: ValueKey('day-title-$day-$savedTitle'),
                label: 'Gün başlığı',
                initialValue: currentTitle,
                hintText: 'Örn. Göğüs ve Arka Kol',
                onChanged: (value) => _draftTitles[day] = value,
                enabled: enabled,
              ),
            ),
            if (!widget.readOnly && dayRows.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: Spacing.sm),
                child: IconButton(
                  tooltip: 'Gün başlığını kaydet',
                  onPressed: enabled ? () => _saveTitle(savedTitle) : null,
                  icon: const Icon(Icons.check),
                ),
              ),
          ],
        ),
        if (_titleError != null)
          Padding(
            padding: const EdgeInsets.only(top: Spacing.xs),
            child: Text(
              _titleError!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        const SizedBox(height: Spacing.md),
        if (dayRows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
            child: Text(
              'Bu güne henüz egzersiz eklenmedi.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (var index = 0; index < dayRows.length; index++)
          ProgramRowCard(
            row: dayRows[index],
            actions: widget.readOnly
                ? const []
                : [
                    IconButton(
                      tooltip: 'Yukarı taşı',
                      onPressed: enabled && index > 0
                          ? () => controller.swapRows(
                              dayRows[index],
                              dayRows[index - 1],
                            )
                          : null,
                      icon: const Icon(Icons.arrow_upward),
                    ),
                    IconButton(
                      tooltip: 'Aşağı taşı',
                      onPressed: enabled && index < dayRows.length - 1
                          ? () => controller.swapRows(
                              dayRows[index],
                              dayRows[index + 1],
                            )
                          : null,
                      icon: const Icon(Icons.arrow_downward),
                    ),
                    IconButton(
                      tooltip: 'Düzenle',
                      onPressed: enabled
                          ? () => _editRow(dayRows[index])
                          : null,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Çıkar',
                      onPressed: enabled
                          ? () => _deleteRow(dayRows[index])
                          : null,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
          ),
        if (!widget.readOnly) ...[
          const SizedBox(height: Spacing.sm),
          SecondaryButton(
            label: ProgramDaysSection.addLabel,
            icon: Icons.add,
            onPressed: enabled ? _addExercise : null,
          ),
        ],
      ],
    );
  }
}

/// Program satırı: egzersiz adı, set × tekrar, dinlenme, ağırlık ve not.
/// Antrenörün düzenleyicisinde ve üyenin program ekranında ortak kullanılır.
class ProgramRowCard extends StatelessWidget {
  const ProgramRowCard({
    super.key,
    required this.row,
    this.actions = const [],
    this.showMuscleGroup = false,
  });

  final ProgramExercise row;
  final List<Widget> actions;

  /// true ise adın altında kas grubu da yazar (üyenin ekranı).
  final bool showMuscleGroup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = row.note;
    return Card(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.lg,
          Spacing.md,
          Spacing.sm,
          Spacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(row.exerciseName, style: theme.textTheme.titleMedium),
            if (showMuscleGroup)
              Text(row.muscleGroup.label, style: theme.textTheme.bodySmall),
            const SizedBox(height: Spacing.xs),
            Text(programRowSummary(row)),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: Spacing.xs),
                child: Text(
                  'Not: $note',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (actions.isNotEmpty)
              Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
          ],
        ),
      ),
    );
  }
}

/// Katalog seçici: arama ve kas grubu süzgeci; yalnızca etkin egzersizler.
/// Seçilen egzersizle kapanır.
class ExercisePickerSheet extends ConsumerStatefulWidget {
  const ExercisePickerSheet({super.key});

  static const String emptyMessage =
      'Katalogda egzersiz yok. Önce katalogdan egzersiz ekleyin.';

  @override
  ConsumerState<ExercisePickerSheet> createState() =>
      _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends ConsumerState<ExercisePickerSheet> {
  String _search = '';
  MuscleGroup? _muscleGroup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // BR-WRK-02: pasif egzersiz yeni satırda seçilemez.
    final exercises = ref
        .watch(exerciseCatalogProvider)
        .whenData(
          (all) => WorkoutUtils.filterExercises(
            all,
            search: _search,
            muscleGroup: _muscleGroup,
            activeOnly: true,
          ),
        );
    final isNarrowed = _search.isNotEmpty || _muscleGroup != null;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Egzersiz seç', style: theme.textTheme.titleLarge),
              const SizedBox(height: Spacing.md),
              SearchField(
                hintText: 'Egzersiz adına göre ara',
                onChanged: (value) => setState(() => _search = value),
              ),
              const SizedBox(height: Spacing.sm),
              FilterChipsBar<MuscleGroup?>(
                options: {
                  null: 'Tümü',
                  for (final group in MuscleGroup.values) group: group.label,
                },
                selected: _muscleGroup,
                onSelected: (value) => setState(() => _muscleGroup = value),
              ),
              Expanded(
                child: AsyncValueView<List<Exercise>>(
                  value: exercises,
                  onRetry: () => ref.invalidate(exerciseCatalogProvider),
                  isEmpty: (items) => items.isEmpty,
                  empty: EmptyState(
                    icon: isNarrowed ? Icons.search_off : Icons.fitness_center,
                    title: isNarrowed
                        ? AppStrings.noSearchResults
                        : ExercisePickerSheet.emptyMessage,
                  ),
                  builder: (items) => ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) => ExerciseTile(
                      exercise: items[index],
                      onTap: () => Navigator.of(context).pop(items[index]),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satır formundan dönen değerler.
typedef ProgramRowInput = ({
  int sets,
  String reps,
  int restSeconds,
  double? weightKg,
  String? note,
});

/// Set, tekrar, dinlenme, ağırlık ve not alt sayfası. "Kaydet" ile girilen
/// değerlerle kapanır.
class ProgramRowSheet extends StatefulWidget {
  const ProgramRowSheet({super.key, required this.exerciseName, this.row});

  final String exerciseName;

  /// Düzenlenen satır; yeni satırda null.
  final ProgramExercise? row;

  @override
  State<ProgramRowSheet> createState() => _ProgramRowSheetState();
}

class _ProgramRowSheetState extends State<ProgramRowSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _sets = TextEditingController(
    text: '${widget.row?.sets ?? 3}',
  );
  late final TextEditingController _reps = TextEditingController(
    text: widget.row?.reps ?? '12',
  );
  late final TextEditingController _rest = TextEditingController(
    text: '${widget.row?.restSeconds ?? 60}',
  );
  late final TextEditingController _weight = TextEditingController(
    text: _weightText(widget.row?.weightKg),
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.row?.note ?? '',
  );

  static String _weightText(double? weight) {
    if (weight == null) return '';
    return weight == weight.roundToDouble()
        ? weight.round().toString()
        : weight.toString().replaceAll('.', ',');
  }

  @override
  void dispose() {
    for (final controller in [_sets, _reps, _rest, _weight, _note]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final weight = _weight.text.trim();
    final ProgramRowInput input = (
      sets: int.parse(_sets.text.trim()),
      reps: _reps.text.trim(),
      restSeconds: int.parse(_rest.text.trim()),
      weightKg: weight.isEmpty ? null : Validators.parseDecimal(weight),
      note: _note.text,
    );
    Navigator.of(context).pop(input);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.exerciseName, style: theme.textTheme.titleLarge),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Set',
                controller: _sets,
                validator: WorkoutValidators.sets,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Tekrar',
                controller: _reps,
                validator: WorkoutValidators.reps,
                hintText: '12 ya da 8-12',
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Dinlenme (saniye)',
                controller: _rest,
                validator: WorkoutValidators.restSeconds,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Ağırlık (kg)',
                controller: _weight,
                validator: WorkoutValidators.weightKg,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                isOptional: true,
              ),
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Not',
                controller: _note,
                validator: WorkoutValidators.rowNote,
                maxLines: 2,
                isOptional: true,
              ),
              const SizedBox(height: Spacing.lg),
              PrimaryButton(label: AppStrings.save, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
