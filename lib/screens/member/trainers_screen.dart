// P-8.3 – S16 Antrenörler ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/slot_utils.dart';
import '../../models/enums.dart';
import '../../models/trainer_profile.dart';
import '../../providers/user/trainers_controller.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_chips_bar.dart';
import '../../widgets/search_field.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';

class MemberTrainersScreen extends ConsumerStatefulWidget {
  const MemberTrainersScreen({super.key});

  static const String notAcceptingLabel = 'Yeni öğrenci almıyor';

  @override
  ConsumerState<MemberTrainersScreen> createState() =>
      _MemberTrainersScreenState();
}

class _MemberTrainersScreenState extends ConsumerState<MemberTrainersScreen> {
  String _search = '';

  /// Seçili uzmanlık; null "Tümü" demektir.
  Specialty? _specialty;

  @override
  Widget build(BuildContext context) {
    // Salonun etkin antrenörleri canlı dinlenir; arama ve uzmanlık süzgeci
    // istemcide uygulanır (liste küçüktür).
    final trainers = ref.watch(gymTrainersProvider);
    final filtered = trainers.whenData(
      (all) =>
          TrainerFilters.apply(all, search: _search, specialty: _specialty),
    );
    final isNarrowed = _search.isNotEmpty || _specialty != null;

    return Scaffold(
      appBar: AppBar(title: Text(Routes.trainerList.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.screen,
                Spacing.sm,
                Spacing.screen,
                Spacing.sm,
              ),
              child: SearchField(
                hintText: 'Antrenör adına göre ara',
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
                child: FilterChipsBar<Specialty?>(
                  options: {
                    null: 'Tümü',
                    for (final specialty in Specialty.values)
                      specialty: specialty.label,
                  },
                  selected: _specialty,
                  onSelected: (value) => setState(() => _specialty = value),
                ),
              ),
            ),
            Expanded(
              child: AsyncValueView<List<TrainerProfile>>(
                value: filtered,
                onRetry: () => ref.invalidate(gymTrainersProvider),
                isEmpty: (items) => items.isEmpty,
                empty: isNarrowed
                    ? const EmptyState(
                        icon: Icons.search_off,
                        title: AppStrings.noSearchResults,
                      )
                    : const EmptyState(
                        icon: Icons.fitness_center,
                        title: 'Salonunuzda henüz antrenör yok',
                      ),
                builder: (items) => ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) =>
                      _TrainerTile(trainer: items[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrainerTile extends StatelessWidget {
  const _TrainerTile({required this.trainer});

  final TrainerProfile trainer;

  @override
  Widget build(BuildContext context) {
    final specialties = [
      for (final specialty in trainer.specialties) specialty.label,
    ].join(', ');
    return ListTile(
      leading: UserAvatar(name: trainer.fullName),
      title: Text(
        trainer.fullName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: specialties.isEmpty
          ? null
          : Text(specialties, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: trainer.isAcceptingClients
          ? const Icon(Icons.chevron_right)
          : const StatusChip(
              label: MemberTrainersScreen.notAcceptingLabel,
              tone: StatusTone.neutral,
            ),
      onTap: () => context.push(
        Routes.trainerDetail.location({'trainerId': trainer.id}),
      ),
    );
  }
}
