// P-9.4 – S19 Antrenman programım ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/workout_utils.dart';
import '../../models/program_exercise.dart';
import '../../models/workout_program.dart';
import '../../providers/workout/program_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_chips_bar.dart';
import '../trainer/client_programs_tab.dart' show programDateRange;
import '../trainer/program_editor_screen.dart' show ProgramRowCard;

class MemberProgramScreen extends ConsumerWidget {
  const MemberProgramScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(Routes.memberProgram.title)),
      body: SafeArea(
        child: AsyncValueView<WorkoutProgram?>(
          value: ref.watch(myActiveProgramProvider),
          onRetry: () => ref.invalidate(myActiveProgramProvider),
          isEmpty: (program) => program == null,
          empty: const EmptyState(
            icon: Icons.fitness_center,
            title: 'Etkin programınız yok',
            description: 'Antrenörünüz program hazırladığında burada görünür.',
          ),
          // Program değişirse (yeni program yayınlanırsa) gün seçimi sıfırlanır.
          builder: (program) =>
              _ProgramView(key: ValueKey(program!.id), program: program),
        ),
      ),
    );
  }
}

class _ProgramView extends ConsumerStatefulWidget {
  const _ProgramView({super.key, required this.program});

  final WorkoutProgram program;

  @override
  ConsumerState<_ProgramView> createState() => _ProgramViewState();
}

class _ProgramViewState extends ConsumerState<_ProgramView> {
  /// Seçili gün. Antrenman kaydı (Ö2) bağlanana kadar son kaydedilen gün
  /// bilinmez; bu yüzden ekran Gün 1 ile açılır (BR-WRK-12).
  late int _day = WorkoutUtils.todaysDayNumber(
    widget.program.daysPerWeek,
    null,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final program = widget.program;
    // Satırlar canlı dinlenir; antrenörün değişikliği yenileme gerektirmeden
    // yansır.
    final request = (programId: program.id, memberId: program.memberId);
    final rows = ref.watch(programRowsProvider(request));
    final day = _day > program.daysPerWeek ? 1 : _day;
    final description = program.description;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.screen),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(program.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: Spacing.xs),
              Text('Hedef: ${program.goal.label}'),
              Text('Antrenör: ${program.trainerName}'),
              Text(programDateRange(program)),
              if (description != null) ...[
                const SizedBox(height: Spacing.sm),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: Spacing.lg),
              AsyncValueView<List<ProgramExercise>>(
                value: rows,
                onRetry: () => ref.invalidate(programRowsProvider(request)),
                builder: (items) {
                  final dayRows = WorkoutUtils.rowsOfDay(items, day);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Gün seçici: Gün 1 … Gün N, başlıklarıyla.
                      FilterChipsBar<int>(
                        options: {
                          for (
                            var number = 1;
                            number <= program.daysPerWeek;
                            number++
                          )
                            number: _dayLabel(items, number),
                        },
                        selected: day,
                        onSelected: (value) => setState(() => _day = value),
                      ),
                      const SizedBox(height: Spacing.md),
                      if (dayRows.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: Spacing.sm,
                          ),
                          child: Text(
                            'Bu gün için egzersiz eklenmemiş.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      for (final row in dayRows)
                        ProgramRowCard(row: row, showMuscleGroup: true),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Gün 1 · Bacak"; günün başlığı yoksa yalnızca "Gün 1".
  static String _dayLabel(List<ProgramExercise> rows, int number) {
    final title = WorkoutUtils.dayTitleOf(rows, number);
    return title == null ? 'Gün $number' : 'Gün $number · $title';
  }
}
