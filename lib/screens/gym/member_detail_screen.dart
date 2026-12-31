// P-6.5, P-6.6, P-7.2 – S33 Üye detayı ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/membership_utils.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../models/gym_visit.dart';
import '../../models/membership.dart';
import '../../providers/membership/members_providers.dart';
import '../../providers/membership/membership_actions_controller.dart';
import '../../providers/membership/payment_providers.dart';
import '../../providers/user/trainers_controller.dart';
import '../../providers/visit/visit_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';
import 'member_payments_section.dart';
import 'visit_tile.dart';
import 'members_screen.dart';

/// Üyelik kaydının durum etiketi. Durumu hâlâ `active` olup bitişi geçmiş
/// üyelik "Süresi doldu" gösterilir (FR-MBR-13).
({String label, StatusTone tone}) membershipStatusChip(
  Membership membership,
  DateTime now,
) {
  if (MembershipUtils.isExpired(membership, now)) {
    return (label: MembershipStatus.expired.label, tone: StatusTone.neutral);
  }
  return switch (membership.status) {
    MembershipStatus.active => (
      label: membership.status.label,
      tone: StatusTone.positive,
    ),
    MembershipStatus.frozen => (
      label: membership.status.label,
      tone: StatusTone.info,
    ),
    MembershipStatus.expired => (
      label: membership.status.label,
      tone: StatusTone.neutral,
    ),
    MembershipStatus.cancelled => (
      label: membership.status.label,
      tone: StatusTone.negative,
    ),
  };
}

/// "1 Ocak 2027 – 30 Ocak 2027"
String membershipDateRange(Membership membership) =>
    '${AppDateUtils.date(membership.startDate)} – '
    '${AppDateUtils.date(membership.endDate)}';

class MemberDetailScreen extends ConsumerWidget {
  const MemberDetailScreen({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref.watch(gymMemberProvider(memberId));
    for (final provider in [
      membershipActionsControllerProvider,
      trainersControllerProvider,
      paymentsControllerProvider,
    ]) {
      ref.listen(provider, (previous, next) {
        if (next.hasError && !next.isLoading) {
          showAppFailure(context, next.error!);
        }
      });
    }
    return Scaffold(
      appBar: AppBar(title: Text(Routes.gymMemberDetail.title)),
      body: SafeArea(
        child: AsyncValueView<AppUser?>(
          value: member,
          onRetry: () => ref.invalidate(gymMemberProvider(memberId)),
          isEmpty: (user) => user == null,
          empty: const EmptyState(
            icon: Icons.person_off_outlined,
            title: AppStrings.errorNotFound,
          ),
          builder: (user) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.screen),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MemberHeader(member: user!),
                    const SizedBox(height: Spacing.xl),
                    _MembershipSection(member: user),
                    // P-6.6: ödemeler yalnızca payment.manage yetkisiyle görünür.
                    PermissionGate(
                      permission: Permissions.paymentManage,
                      child: Padding(
                        padding: const EdgeInsets.only(top: Spacing.xl),
                        child: MemberPaymentsSection(member: user),
                      ),
                    ),
                    // P-7.2: son girişler yalnızca visit.manage yetkisiyle görünür.
                    PermissionGate(
                      permission: Permissions.visitManage,
                      child: Padding(
                        padding: const EdgeInsets.only(top: Spacing.xl),
                        child: _RecentVisitsSection(memberId: user.id),
                      ),
                    ),
                    if (user.role == UserRole.member)
                      PermissionGate(
                        permission: Permissions.trainerAssign,
                        child: Padding(
                          padding: const EdgeInsets.only(top: Spacing.xl),
                          child: _MakeTrainerButton(member: user),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Üst bölüm: ad, e-posta, telefon.
class _MemberHeader extends StatelessWidget {
  const _MemberHeader({required this.member});

  final AppUser member;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phone = member.phone;
    return Row(
      children: [
        UserAvatar(name: member.fullName, radius: 28),
        const SizedBox(width: Spacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(member.fullName, style: theme.textTheme.titleLarge),
              Text(member.email, style: theme.textTheme.bodyMedium),
              if (phone != null) Text(phone, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

/// Üyelik kartı, duruma göre işlemler ve geçmiş üyelikler.
class _MembershipSection extends ConsumerWidget {
  const _MembershipSection({required this.member});

  final AppUser member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView<List<Membership>>(
      value: ref.watch(memberMembershipsProvider(member.id)),
      onRetry: () => ref.invalidate(memberMembershipsProvider(member.id)),
      builder: (memberships) {
        final now = DateTime.now();
        final status = MembershipUtils.displayStatus(memberships, now);
        // Kartta, durumu belirleyen üyelik gösterilir: geçerli, dondurulmuş
        // ya da ileri tarihli olan; yoksa en son biten.
        final current = MembershipUtils.currentMembership(memberships, now);
        final shown =
            current ?? MembershipUtils.latestExpired(memberships, now);
        final history = [
          for (final membership in memberships)
            if (membership.id != shown?.id) membership,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(title: 'Üyelik'),
            const SizedBox(height: Spacing.sm),
            _MembershipCard(membership: shown, status: status, now: now),
            const SizedBox(height: Spacing.md),
            PermissionGate(
              permission: Permissions.membershipManage,
              child: _MembershipActions(
                member: member,
                current: current,
                now: now,
              ),
            ),
            if (history.isNotEmpty) ...[
              const SizedBox(height: Spacing.xl),
              const SectionHeader(title: 'Geçmiş üyelikler'),
              for (final membership in history)
                _HistoryTile(membership: membership, now: now),
            ],
          ],
        );
      },
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({
    required this.membership,
    required this.status,
    required this.now,
  });

  final Membership? membership;
  final MemberDisplayStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final membership = this.membership;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    membership?.packageName ?? 'Üyelik kaydı yok',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                StatusChip(label: status.label, tone: memberStatusTone(status)),
              ],
            ),
            if (membership != null) ...[
              const SizedBox(height: Spacing.sm),
              Text(membershipDateRange(membership)),
              const SizedBox(height: Spacing.xs),
              Text(
                MembershipUtils.isUpcoming(membership, now)
                    ? '${AppDateUtils.date(membership.startDate)} tarihinde '
                          'başlıyor'
                    : MembershipUtils.remainingLabel(membership, now),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Üyeliğin durumuna göre gösterilen işlemler (modules/membership.md, Bölüm 4).
class _MembershipActions extends ConsumerWidget {
  const _MembershipActions({
    required this.member,
    required this.current,
    required this.now,
  });

  final AppUser member;

  /// Geçerli, dondurulmuş ya da ileri tarihli üyelik; yoksa null.
  final Membership? current;
  final DateTime now;

  void _openForm(BuildContext context) {
    context.push(Routes.membershipForm.location({'memberId': member.id}));
  }

  Future<void> _freeze(BuildContext context, WidgetRef ref) async {
    final gym = ref.read(currentGymProvider).value;
    final right = gym == null
        ? null
        : MembershipUtils.remainingFreezeDays(
            current!,
            gym.settings.freezeMaxDays,
          );
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Üyeliği dondur',
      message:
          'Üyelik devam ettirilene kadar ${member.fullName} salona giriş '
          'yapamaz.${right == null ? '' : ' Kalan dondurma hakkı: $right gün.'}',
      confirmLabel: 'Dondur',
    );
    if (!confirmed) return;
    final ok = await ref
        .read(membershipActionsControllerProvider.notifier)
        .freeze(current!.id);
    if (ok && context.mounted) showAppMessage(context, 'Üyelik donduruldu.');
  }

  Future<void> _resume(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Üyeliği devam ettir',
      message:
          'Üyelik yeniden etkin olacak ve bitiş tarihi dondurulan gün kadar '
          'ileri alınacak.',
      confirmLabel: 'Devam ettir',
    );
    if (!confirmed) return;
    final ok = await ref
        .read(membershipActionsControllerProvider.notifier)
        .resume(current!.id);
    if (ok && context.mounted) {
      showAppMessage(context, 'Üyelik devam ettirildi.');
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final reason = await ConfirmDialog.showWithReason(
      context,
      title: 'Üyeliği iptal et',
      message:
          'İptal edilen üyelik geri alınamaz. Ödeme kaydı değişmez; '
          'gerekiyorsa ödemeyi ayrıca iptal edin.',
      confirmLabel: AppStrings.cancelAction,
      reasonLabel: 'İptal nedeni',
      reasonValidator: MembershipValidators.cancelReason,
      isDestructive: true,
    );
    if (reason == null) return;
    final ok = await ref
        .read(membershipActionsControllerProvider.notifier)
        .cancel(current!.id, reason);
    if (ok && context.mounted) showAppMessage(context, 'Üyelik iptal edildi.');
  }

  Future<void> _remind(BuildContext context, WidgetRef ref) async {
    final ok = await ref
        .read(membershipActionsControllerProvider.notifier)
        .sendReminder(current!.id);
    if (ok && context.mounted) {
      showAppMessage(context, 'Hatırlatma gönderildi.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = ref.watch(membershipActionsControllerProvider).isLoading;
    // Dondurma hakkının onay penceresinde gösterilebilmesi için salon kaydı
    // dinlenir.
    ref.watch(currentGymProvider);
    final current = this.current;

    // Üyelik yok ya da süresi dolmuş: "Üyelik ver".
    if (current == null) {
      return PrimaryButton(
        label: 'Üyelik ver',
        icon: Icons.add,
        onPressed: isBusy ? null : () => _openForm(context),
      );
    }
    final List<Widget> actions;
    if (current.status == MembershipStatus.frozen) {
      actions = [
        SecondaryButton(
          label: 'Devam ettir',
          icon: Icons.play_arrow_outlined,
          expand: false,
          onPressed: isBusy ? null : () => _resume(context, ref),
        ),
        _cancelButton(context, ref, isBusy),
      ];
    } else {
      final isValid = MembershipUtils.isCurrentlyValid(current, now);
      actions = [
        SecondaryButton(
          label: 'Yenile',
          icon: Icons.autorenew,
          expand: false,
          onPressed: isBusy ? null : () => _openForm(context),
        ),
        // Yalnızca geçerli üyelik dondurulabilir (BR-MBR-09).
        if (isValid)
          SecondaryButton(
            label: 'Dondur',
            icon: Icons.ac_unit,
            expand: false,
            onPressed: isBusy ? null : () => _freeze(context, ref),
          ),
        // BR-MBR-17
        if (MembershipUtils.isExpiringSoon(current, now))
          SecondaryButton(
            label: 'Hatırlat',
            icon: Icons.notifications_active_outlined,
            expand: false,
            onPressed: isBusy ? null : () => _remind(context, ref),
          ),
        _cancelButton(context, ref, isBusy),
      ];
    }
    return Wrap(spacing: Spacing.sm, runSpacing: Spacing.sm, children: actions);
  }

  Widget _cancelButton(BuildContext context, WidgetRef ref, bool isBusy) {
    return SecondaryButton(
      label: AppStrings.cancelAction,
      icon: Icons.block,
      expand: false,
      onPressed: isBusy ? null : () => _cancel(context, ref),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.membership, required this.now});

  final Membership membership;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final chip = membershipStatusChip(membership, now);
    final reason = membership.cancelReason;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(membership.packageName),
      subtitle: Text(
        reason == null
            ? membershipDateRange(membership)
            : '${membershipDateRange(membership)}\nNeden: $reason',
      ),
      isThreeLine: reason != null,
      trailing: StatusChip(label: chip.label, tone: chip.tone),
    );
  }
}

/// "Antrenör yap" işlemi (BR-USR-04).
class _MakeTrainerButton extends ConsumerWidget {
  const _MakeTrainerButton({required this.member});

  final AppUser member;

  Future<void> _assign(BuildContext context, WidgetRef ref) async {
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
    if (ok && context.mounted) {
      showAppMessage(context, '${member.fullName} antrenör yapıldı.');
      // Kullanıcı artık üye değildir; üyeler listesine dönülür.
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SecondaryButton(
      label: 'Antrenör yap',
      icon: Icons.fitness_center,
      isLoading: ref.watch(trainersControllerProvider).isLoading,
      onPressed: () => _assign(context, ref),
    );
  }
}

// P-7.2
/// Üyenin son 10 giriş-çıkış kaydı.
class _RecentVisitsSection extends ConsumerWidget {
  const _RecentVisitsSection({required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Son girişler'),
        AsyncValueView<List<GymVisit>>(
          value: ref.watch(memberRecentVisitsProvider(memberId)),
          onRetry: () => ref.invalidate(memberRecentVisitsProvider(memberId)),
          isEmpty: (items) => items.isEmpty,
          empty: Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
            child: Text(
              'Giriş kaydı yok.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          builder: (items) => Column(
            children: [for (final visit in items) VisitTile(visit: visit)],
          ),
        ),
      ],
    );
  }
}
