// P-10.3 – S26 Öğrenci detayının "Takviye" sekmesi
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
import '../../models/supplement_plan.dart';
import '../../providers/supplement/supplement_plan_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';

/// Plan durumunun etiket rengi.
StatusTone planStatusTone(PlanStatus status) =>
    status == PlanStatus.active ? StatusTone.positive : StatusTone.neutral;

/// Öğrencinin takviye planları: etkin olan üstte, sonra arşivlenenler.
/// "Yeni plan" düzenleyiciyi boş açar.
class ClientSupplementPlansTab extends ConsumerWidget {
  const ClientSupplementPlansTab({super.key, required this.memberId});

  final String memberId;

  static const String newLabel = 'Yeni plan';

  void _open(BuildContext context, String planId) {
    context.push(
      Routes.supplementPlanEditor.location({
        'memberId': memberId,
        'planId': planId,
      }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView<List<SupplementPlan>>(
      value: ref.watch(memberPlansProvider(memberId)),
      onRetry: () => ref.invalidate(memberPlansProvider(memberId)),
      builder: (plans) => ListView(
        padding: const EdgeInsets.all(Spacing.screen),
        children: [
          PermissionGate(
            permission: Permissions.supplementPlanManage,
            child: SecondaryButton(
              label: newLabel,
              icon: Icons.add,
              onPressed: () => _open(context, AppConstants.newRecordId),
            ),
          ),
          if (plans.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: Spacing.xl),
              child: EmptyState(
                icon: Icons.medication_outlined,
                title: 'Bu öğrencinin takviye planı yok',
              ),
            ),
          for (final plan in plans)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                plan.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${plan.items.length} kalem • '
                '${AppDateUtils.range(plan.startDate, plan.endDate)}',
              ),
              trailing: StatusChip(
                label: plan.status.label,
                tone: planStatusTone(plan.status),
              ),
              onTap: () => _open(context, plan.id),
            ),
        ],
      ),
    );
  }
}
