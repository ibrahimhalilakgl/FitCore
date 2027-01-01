// P-9.3 – S26 Öğrenci detayının "Program" sekmesi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../models/enums.dart';
import '../../models/workout_program.dart';
import '../../providers/workout/program_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';

/// Program durumunun etiket rengi (docs/05, Bölüm 2).
StatusTone programStatusTone(ProgramStatus status) {
  return switch (status) {
    ProgramStatus.active => StatusTone.positive,
    ProgramStatus.draft => StatusTone.info,
    ProgramStatus.archived => StatusTone.neutral,
  };
}

/// "4 Ocak 2027 – 1 Mart 2027" ya da bitişi yoksa "4 Ocak 2027'den itibaren".
String programDateRange(WorkoutProgram program) {
  final start = AppDateUtils.date(program.startDate);
  final end = program.endDate;
  return end == null
      ? 'Başlangıç: $start'
      : '$start – ${AppDateUtils.date(end)}';
}

/// Öğrencinin programları: etkin olan üstte, sonra taslaklar ve
/// arşivlenenler. "Yeni program" düzenleyiciyi boş açar.
class ClientProgramsTab extends ConsumerWidget {
  const ClientProgramsTab({super.key, required this.memberId});

  final String memberId;

  static const String newLabel = 'Yeni program';

  void _open(BuildContext context, String programId) {
    context.push(
      Routes.programEditor.location({
        'memberId': memberId,
        'programId': programId,
      }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView<List<WorkoutProgram>>(
      value: ref.watch(memberProgramsProvider(memberId)),
      onRetry: () => ref.invalidate(memberProgramsProvider(memberId)),
      builder: (programs) => ListView(
        padding: const EdgeInsets.all(Spacing.screen),
        children: [
          PermissionGate(
            permission: Permissions.programManage,
            child: SecondaryButton(
              label: newLabel,
              icon: Icons.add,
              onPressed: () => _open(context, AppConstants.newRecordId),
            ),
          ),
          if (programs.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: Spacing.xl),
              child: EmptyState(
                icon: Icons.fitness_center,
                title: 'Bu öğrencinin programı yok',
              ),
            ),
          for (final program in programs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                program.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${program.goal.label} • ${programDateRange(program)}',
              ),
              trailing: StatusChip(
                label: program.status.label,
                tone: programStatusTone(program.status),
              ),
              onTap: () => _open(context, program.id),
            ),
        ],
      ),
    );
  }
}
