// P-5.2 – S39 Salon başvuruları ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/gym_rules.dart';
import '../../models/enums.dart';
import '../../models/gym_application.dart';
import '../../providers/gym/gym_review_controller.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_chips_bar.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';

/// Başvuru durumunun etiket rengi.
StatusTone applicationTone(ApplicationStatus status) => switch (status) {
  ApplicationStatus.pending => StatusTone.warning,
  ApplicationStatus.approved => StatusTone.positive,
  ApplicationStatus.rejected => StatusTone.negative,
};

class GymApplicationsScreen extends ConsumerStatefulWidget {
  const GymApplicationsScreen({super.key});

  @override
  ConsumerState<GymApplicationsScreen> createState() =>
      _GymApplicationsScreenState();
}

class _GymApplicationsScreenState extends ConsumerState<GymApplicationsScreen> {
  ApplicationStatus _status = ApplicationStatus.pending;

  static const Map<ApplicationStatus, String> _filters = {
    ApplicationStatus.pending: 'Bekleyen',
    ApplicationStatus.approved: 'Onaylanan',
    ApplicationStatus.rejected: 'Reddedilen',
  };

  @override
  Widget build(BuildContext context) {
    final applications = ref.watch(gymApplicationsProvider(_status));
    ref.listen(gymReviewControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(Routes.adminApplications.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(Spacing.screen),
              child: FilterChipsBar<ApplicationStatus>(
                options: _filters,
                selected: _status,
                onSelected: (status) => setState(() => _status = status),
              ),
            ),
            Expanded(
              child: AsyncValueView<List<GymApplication>>(
                value: applications,
                onRetry: () => ref.invalidate(gymApplicationsProvider(_status)),
                isEmpty: (items) => items.isEmpty,
                empty: EmptyState(
                  icon: Icons.inbox_outlined,
                  title: switch (_status) {
                    ApplicationStatus.pending => 'Bekleyen başvuru yok',
                    ApplicationStatus.approved => 'Onaylanan başvuru yok',
                    ApplicationStatus.rejected => 'Reddedilen başvuru yok',
                  },
                ),
                builder: (items) => ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final application = items[index];
                    final createdAt = application.createdAt;
                    return ListTile(
                      title: Text(
                        application.gymName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          application.city,
                          application.applicantName,
                          if (createdAt != null)
                            AppDateUtils.shortDate(createdAt),
                        ].join(' • '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: StatusChip(
                        label: application.status.label,
                        tone: applicationTone(application.status),
                      ),
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) =>
                            GymApplicationDetailSheet(application: application),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Başvurunun tüm bilgileri ve bekleyen başvuruda "Onayla" / "Reddet".
class GymApplicationDetailSheet extends ConsumerWidget {
  const GymApplicationDetailSheet({super.key, required this.application});

  final GymApplication application;

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Başvuruyu onayla',
      message:
          '${application.gymName} salonu oluşturulacak ve '
          '${application.applicantName} bu salonun yöneticisi olacak.',
      confirmLabel: AppStrings.approve,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(gymReviewControllerProvider.notifier)
        .approve(application);
    if (ok && context.mounted) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Başvuru onaylandı; salon oluşturuldu.');
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    // Ret nedeni zorunludur (BR-GYM-06).
    final reason = await ConfirmDialog.showWithReason(
      context,
      title: 'Başvuruyu reddet',
      message: 'Ret nedeni başvurana gösterilir.',
      confirmLabel: AppStrings.reject,
      reasonLabel: 'Ret nedeni',
      reasonValidator: GymValidators.rejectionReason,
      isDestructive: true,
    );
    if (reason == null) return;
    final ok = await ref
        .read(gymReviewControllerProvider.notifier)
        .reject(application, reason);
    if (ok && context.mounted) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Başvuru reddedildi.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isBusy = ref.watch(gymReviewControllerProvider).isLoading;
    final createdAt = application.createdAt;
    final rows = <(String, String)>[
      ('Şehir', application.city),
      ('Adres', application.address),
      ('Telefon', application.phone),
      if (application.description != null)
        ('Açıklama', application.description!),
      ('Başvuran', application.applicantName),
      ('E-posta', application.applicantEmail),
      if (createdAt != null) ('Başvuru tarihi', AppDateUtils.date(createdAt)),
      if (application.rejectionReason != null)
        ('Ret nedeni', application.rejectionReason!),
    ];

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    application.gymName,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                StatusChip(
                  label: application.status.label,
                  tone: applicationTone(application.status),
                ),
              ],
            ),
            const SizedBox(height: Spacing.md),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(child: Text(value)),
                  ],
                ),
              ),
            if (application.status == ApplicationStatus.pending)
              PermissionGate(
                permission: Permissions.gymReview,
                child: Padding(
                  padding: const EdgeInsets.only(top: Spacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PrimaryButton(
                        label: AppStrings.approve,
                        isLoading: isBusy,
                        onPressed: () => _approve(context, ref),
                      ),
                      const SizedBox(height: Spacing.sm),
                      SecondaryButton(
                        label: AppStrings.reject,
                        isLoading: isBusy,
                        onPressed: () => _reject(context, ref),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
