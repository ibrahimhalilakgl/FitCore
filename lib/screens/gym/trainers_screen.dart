// P-4.4 – S36 Antrenör yönetimi ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../models/app_user.dart';
import '../../models/trainer_profile.dart';
import '../../providers/user/trainers_controller.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/search_field.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';

class TrainersScreen extends ConsumerWidget {
  const TrainersScreen({super.key});

  static void _openAddSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const AddTrainerSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trainers = ref.watch(gymTrainersProvider);
    final canAssign = ref
        .watch(permissionsProvider)
        .contains(Permissions.trainerAssign);
    ref.listen(trainersControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(Routes.gymTrainers.title)),
      floatingActionButton: canAssign && (trainers.value?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: () => _openAddSheet(context),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Antrenör ekle'),
            )
          : null,
      body: SafeArea(
        child: AsyncValueView<List<TrainerProfile>>(
          value: trainers,
          onRetry: () => ref.invalidate(gymTrainersProvider),
          isEmpty: (items) => items.isEmpty,
          empty: EmptyState(
            icon: Icons.sports_outlined,
            title: 'Henüz antrenör yok',
            description:
                'Salonunuzun üyelerinden birini antrenör yapabilirsiniz.',
            actionLabel: canAssign ? 'Antrenör ekle' : null,
            onAction: canAssign ? () => _openAddSheet(context) : null,
          ),
          builder: (items) => ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final trainer = items[index];
              return ListTile(
                leading: UserAvatar(name: trainer.fullName),
                title: Text(
                  trainer.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  trainer.specialties.isEmpty
                      ? 'Uzmanlık alanı belirtilmemiş'
                      : trainer.specialties.map((s) => s.label).join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: StatusChip(
                  label: trainer.isAcceptingClients
                      ? 'Öğrenci alıyor'
                      : 'Öğrenci almıyor',
                  tone: trainer.isAcceptingClients
                      ? StatusTone.positive
                      : StatusTone.neutral,
                ),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => TrainerDetailSheet(trainer: trainer),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Salonun üyeleri arasında arama yapıp seçilen üyeyi antrenör yapar.
class AddTrainerSheet extends ConsumerStatefulWidget {
  const AddTrainerSheet({super.key});

  @override
  ConsumerState<AddTrainerSheet> createState() => _AddTrainerSheetState();
}

class _AddTrainerSheetState extends ConsumerState<AddTrainerSheet> {
  String _search = '';

  Future<void> _assign(AppUser member) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Antrenör yap',
      message:
          '${member.fullName} antrenör olacak; antrenör ana sayfasını görecek '
          've üyeler ondan randevu isteyebilecek.',
      confirmLabel: 'Antrenör yap',
    );
    if (!confirmed) return;
    final ok = await ref
        .read(trainersControllerProvider.notifier)
        .assign(member);
    if (ok && mounted) {
      Navigator.of(context).pop();
      showAppMessage(context, '${member.fullName} antrenör yapıldı.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(gymMemberSearchProvider(_search));
    final isBusy = ref.watch(trainersControllerProvider).isLoading;
    final height = MediaQuery.sizeOf(context).height * 0.7;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: Spacing.screen,
          right: Spacing.screen,
          bottom: MediaQuery.viewInsetsOf(context).bottom + Spacing.lg,
        ),
        child: SizedBox(
          height: height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(title: 'Antrenör ekle'),
              const SizedBox(height: Spacing.sm),
              SearchField(
                hintText: 'Üyeler arasında ada göre ara',
                onChanged: (value) => setState(() => _search = value),
              ),
              const SizedBox(height: Spacing.sm),
              Expanded(
                child: AsyncValueView<List<AppUser>>(
                  value: members,
                  onRetry: () =>
                      ref.invalidate(gymMemberSearchProvider(_search)),
                  isEmpty: (items) => items.isEmpty,
                  empty: EmptyState(
                    icon: Icons.person_search_outlined,
                    title: _search.isEmpty
                        ? 'Salonunuzda antrenör yapılabilecek üye yok'
                        : AppStrings.noSearchResults,
                  ),
                  builder: (items) => ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final member = items[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: UserAvatar(name: member.fullName),
                        title: Text(
                          member.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          member.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        enabled: !isBusy,
                        onTap: () => _assign(member),
                      );
                    },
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

/// Antrenörün profil özeti ve "Antrenörlükten çıkar" işlemi.
class TrainerDetailSheet extends ConsumerWidget {
  const TrainerDetailSheet({super.key, required this.trainer});

  final TrainerProfile trainer;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Antrenörlükten çıkar',
      message:
          '${trainer.fullName} yeniden üye olacak; antrenör profili kapanacak '
          've öğrencileriyle ilişkisi sonlanacak.',
      confirmLabel: 'Antrenörlükten çıkar',
      isDestructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(trainersControllerProvider.notifier)
        .remove(trainer.id);
    if (!context.mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, '${trainer.fullName} antrenörlükten çıkarıldı.');
    } else {
      // Yaklaşan randevu varsa neden burada gösterilir.
      final error = ref.read(trainersControllerProvider).error;
      if (error != null) showAppFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isBusy = ref.watch(trainersControllerProvider).isLoading;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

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
                UserAvatar(name: trainer.fullName, radius: 28),
                const SizedBox(width: Spacing.lg),
                Expanded(
                  child: Text(
                    trainer.fullName,
                    style: theme.textTheme.titleLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.md),
            Text(
              trainer.bio ?? 'Tanıtım yazısı eklenmemiş.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Spacing.sm),
            Text(
              '${trainer.experienceYears} yıl deneyim • '
              '${trainer.specialties.isEmpty ? 'Uzmanlık alanı belirtilmemiş' : trainer.specialties.map((s) => s.label).join(', ')}',
              style: muted,
            ),
            const SizedBox(height: Spacing.lg),
            // Bu iki bölümün içeriği P-8.7'de eklenecek.
            const SectionHeader(title: 'Öğrencileri'),
            Text(
              'Bu bölüm antrenör ve randevu modülüyle eklenecek.',
              style: muted,
            ),
            const SizedBox(height: Spacing.md),
            const SectionHeader(title: 'Randevuları'),
            Text(
              'Bu bölüm antrenör ve randevu modülüyle eklenecek.',
              style: muted,
            ),
            PermissionGate(
              permission: Permissions.trainerAssign,
              child: Padding(
                padding: const EdgeInsets.only(top: Spacing.xl),
                child: SecondaryButton(
                  label: 'Antrenörlükten çıkar',
                  icon: Icons.person_remove_outlined,
                  isLoading: isBusy,
                  onPressed: () => _remove(context, ref),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
