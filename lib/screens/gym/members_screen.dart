// P-6.3 – S32 Üyeler ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/membership_utils.dart';
import '../../providers/membership/members_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_chips_bar.dart';
import '../../widgets/search_field.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';

/// Üyelik durumunun etiket rengi (docs/05, Bölüm 2).
StatusTone memberStatusTone(MemberDisplayStatus status) {
  return switch (status) {
    MemberDisplayStatus.active => StatusTone.positive,
    MemberDisplayStatus.expiringSoon => StatusTone.warning,
    MemberDisplayStatus.frozen => StatusTone.info,
    MemberDisplayStatus.expired => StatusTone.neutral,
    MemberDisplayStatus.none => StatusTone.neutral,
  };
}

class MembersScreen extends ConsumerStatefulWidget {
  const MembersScreen({super.key});

  @override
  ConsumerState<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends ConsumerState<MembersScreen> {
  String _search = '';
  MemberFilter _filter = MemberFilter.all;

  @override
  Widget build(BuildContext context) {
    // Süresi dolanların işaretlenmesi ve dondurma hakkı dolanların devam
    // ettirilmesi ekranı bekletmeden çalışır (BR-MBR-11, BR-MBR-13).
    ref.watch(membershipMaintenanceProvider);
    final rows = ref
        .watch(memberRowsProvider(_search))
        .whenData((all) => MemberRows.filter(all, _filter));
    final isNarrowed = _search.isNotEmpty || _filter != MemberFilter.all;

    return Scaffold(
      appBar: AppBar(title: Text(Routes.gymMembers.title)),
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
                hintText: 'Üye adına göre ara',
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
                child: FilterChipsBar<MemberFilter>(
                  options: {
                    for (final filter in MemberFilter.values)
                      filter: filter.label,
                  },
                  selected: _filter,
                  onSelected: (filter) => setState(() => _filter = filter),
                ),
              ),
            ),
            Expanded(
              child: AsyncValueView<List<MemberRow>>(
                value: rows,
                onRetry: () {
                  ref.invalidate(gymMembersProvider(_search));
                  ref.invalidate(gymMembershipsProvider);
                },
                isEmpty: (items) => items.isEmpty,
                empty: isNarrowed
                    ? const EmptyState(
                        icon: Icons.search_off,
                        title: AppStrings.noSearchResults,
                      )
                    : const EmptyState(
                        icon: Icons.group_outlined,
                        title: 'Salonunuza katılan üye yok',
                        description:
                            'Kullanıcılar uygulamadan salonunuzu seçerek '
                            'katılır.',
                      ),
                builder: (items) => ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) =>
                      _MemberTile(row: items[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.row});

  final MemberRow row;

  @override
  Widget build(BuildContext context) {
    final subtitle = MemberRows.subtitle(
      row,
      DateTime.now(),
      AppDateUtils.date,
    );
    return ListTile(
      leading: UserAvatar(name: row.user.fullName),
      title: Text(
        row.user.fullName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: StatusChip(
        label: row.status.label,
        tone: memberStatusTone(row.status),
      ),
      onTap: () => context.push(
        Routes.gymMemberDetail.location({'memberId': row.user.id}),
      ),
    );
  }
}
