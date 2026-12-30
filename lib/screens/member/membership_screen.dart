// P-6.7 – S14 Üyeliğim ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/membership_utils.dart';
import '../../models/enums.dart';
import '../../models/membership.dart';
import '../../models/payment.dart';
import '../../providers/membership/my_membership_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/permission_gate.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';
import '../gym/member_detail_screen.dart'
    show membershipDateRange, membershipStatusChip;
import '../gym/member_payments_section.dart' show PaymentTile;
import '../gym/members_screen.dart' show memberStatusTone;

class MembershipScreen extends ConsumerWidget {
  const MembershipScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(Routes.membership.title)),
      body: SafeArea(
        child: AsyncValueView<List<Membership>>(
          value: ref.watch(myMembershipsProvider),
          onRetry: () => ref.invalidate(myMembershipsProvider),
          builder: (memberships) {
            final now = DateTime.now();
            // Geçerlilik her zaman tarihlere bakılarak belirlenir; yalnızca
            // `status` alanına güvenilmez (FR-MBR-13).
            final current = MembershipUtils.currentMembership(memberships, now);
            final history = [
              for (final membership in memberships)
                if (membership.id != current?.id) membership,
            ];
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Spacing.screen),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (current == null)
                        const EmptyState(
                          icon: Icons.card_membership_outlined,
                          title: 'Etkin üyeliğiniz yok',
                          description:
                              'Üyelik için salonunuzun yönetimine başvurun.',
                        )
                      else
                        _CurrentMembershipCard(
                          membership: current,
                          status: MembershipUtils.displayStatus(
                            memberships,
                            now,
                          ),
                          now: now,
                        ),
                      if (history.isNotEmpty) ...[
                        const SizedBox(height: Spacing.xl),
                        const SectionHeader(title: 'Geçmiş üyelikler'),
                        for (final membership in history)
                          _HistoryTile(membership: membership, now: now),
                      ],
                      const PermissionGate(
                        permission: Permissions.paymentReadOwn,
                        child: _PaymentsSection(),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Üyelik durumuna göre üstte gösterilen bilgi bandı; gerekmiyorsa null.
({String message, StatusTone tone})? membershipNotice(
  Membership membership,
  DateTime now,
) {
  if (membership.status == MembershipStatus.frozen) {
    final frozenAt = membership.freezeStartDate;
    return (
      message: frozenAt == null
          ? 'Üyeliğiniz donduruldu.'
          : 'Üyeliğiniz ${AppDateUtils.date(frozenAt)} tarihinde donduruldu.',
      tone: StatusTone.info,
    );
  }
  if (MembershipUtils.isUpcoming(membership, now)) {
    return (
      message:
          'Üyeliğiniz ${AppDateUtils.date(membership.startDate)} tarihinde '
          'başlıyor.',
      tone: StatusTone.info,
    );
  }
  // BR-MBR-18
  if (MembershipUtils.isExpiringSoon(membership, now)) {
    final isLastDay =
        MembershipUtils.calendarDaysBetween(now, membership.endDate) == 0;
    final days = MembershipUtils.remainingDays(membership, now);
    return (
      message: isLastDay
          ? 'Üyeliğiniz bugün bitiyor.'
          : 'Üyeliğiniz $days gün sonra bitiyor.',
      tone: StatusTone.warning,
    );
  }
  return null;
}

/// Etkin üyelik kartı: paket adı, halka göstergeyle kalan gün, başlangıç ve
/// bitiş tarihi, durum etiketi.
class _CurrentMembershipCard extends StatelessWidget {
  const _CurrentMembershipCard({
    required this.membership,
    required this.status,
    required this.now,
  });

  final Membership membership;
  final MemberDisplayStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notice = membershipNotice(membership, now);
    final isUpcoming = MembershipUtils.isUpcoming(membership, now);
    // Henüz başlamamış üyelikte kalan gün, üyeliğin toplam süresidir.
    final totalDays =
        MembershipUtils.calendarDaysBetween(
          membership.startDate,
          membership.endDate,
        ) +
        1;
    final remaining = isUpcoming
        ? totalDays
        : MembershipUtils.remainingDays(membership, now);
    final fraction = totalDays <= 0
        ? 0.0
        : (remaining / totalDays).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notice != null) ...[
          InfoBanner(message: notice.message, tone: notice.tone),
          const SizedBox(height: Spacing.md),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        membership.packageName,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    StatusChip(
                      label: status.label,
                      tone: memberStatusTone(status),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.lg),
                SizedBox.square(
                  dimension: 148,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: fraction,
                          strokeWidth: 10,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$remaining',
                            key: const ValueKey('membership-remaining-days'),
                            style: theme.textTheme.displayMedium,
                          ),
                          Text('gün', style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Spacing.lg),
                _DateRow(label: 'Başlangıç', date: membership.startDate),
                _DateRow(label: 'Bitiş', date: membership.endDate),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.label, required this.date});

  final String label;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(AppDateUtils.date(date)),
        ],
      ),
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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(membership.packageName),
      subtitle: Text(membershipDateRange(membership)),
      trailing: StatusChip(label: chip.label, tone: chip.tone),
    );
  }
}

/// Üyenin ödemeleri; yalnızca görüntülenir.
class _PaymentsSection extends ConsumerWidget {
  const _PaymentsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Spacing.xl),
        const SectionHeader(title: 'Ödemeler'),
        AsyncValueView<List<Payment>>(
          value: ref.watch(myPaymentsProvider),
          onRetry: () => ref.invalidate(myPaymentsProvider),
          isEmpty: (items) => items.isEmpty,
          empty: Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
            child: Text(
              'Ödeme kaydı yok.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          builder: (items) => Column(
            children: [
              for (final payment in items) PaymentTile(payment: payment),
            ],
          ),
        ),
      ],
    );
  }
}
