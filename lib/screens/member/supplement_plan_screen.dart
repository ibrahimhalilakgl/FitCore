// P-10.4 – S20 Takviye planım ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/supplement_utils.dart';
import '../../models/supplement_plan.dart';
import '../../providers/supplement/supplement_catalog_providers.dart';
import '../../providers/supplement/supplement_plan_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../trainer/supplement_plan_editor_screen.dart'
    show DoctorWarningBanner, PlanItemCard;

class MemberSupplementPlanScreen extends ConsumerWidget {
  const MemberSupplementPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(Routes.memberSupplements.title)),
      body: SafeArea(
        child: Column(
          children: [
            // BR-SUP-08: hekim uyarısı her zaman görünür; kapatılamaz.
            const Padding(
              padding: EdgeInsets.fromLTRB(
                Spacing.screen,
                Spacing.sm,
                Spacing.screen,
                0,
              ),
              child: DoctorWarningBanner(),
            ),
            Expanded(
              child: AsyncValueView<SupplementPlan?>(
                value: ref.watch(myActivePlanProvider),
                onRetry: () => ref.invalidate(myActivePlanProvider),
                isEmpty: (plan) => plan == null,
                empty: const EmptyState(
                  icon: Icons.medication_outlined,
                  title: 'Etkin takviye planınız yok',
                  description:
                      'Antrenörünüz plan hazırladığında burada görünür.',
                ),
                builder: (plan) => _PlanView(plan: plan!),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanView extends ConsumerWidget {
  const _PlanView({required this.plan});

  final SupplementPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Uyarı metni kaleme kopyalanmaz; katalogdaki güncel uyarı gösterilir
    // (BR-SUP-07). Katalog okunamazsa plan yine gösterilir, uyarısız.
    final warnings = {
      for (final supplement
          in ref.watch(supplementCatalogProvider).value ?? const [])
        if (supplement.warnings != null) supplement.id: supplement.warnings!,
    };
    final note = plan.generalNote;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.screen),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(plan.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: Spacing.xs),
              Text('Antrenör: ${plan.trainerName}'),
              Text(AppDateUtils.range(plan.startDate, plan.endDate)),
              if (note != null) ...[
                const SizedBox(height: Spacing.sm),
                Text(
                  note,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              // Kalemler kullanım zamanına göre gruplanır.
              for (final group in SupplementUtils.groupByTiming(
                plan.items,
              )) ...[
                const SizedBox(height: Spacing.lg),
                SectionHeader(title: group.timing.label),
                for (final item in group.items)
                  PlanItemCard(
                    item: item,
                    showTiming: false,
                    footnote: warnings[item.supplementId],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
