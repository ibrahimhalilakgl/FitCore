// P-8.7, P-9.3, P-10.3 – S26 Öğrenci detayı ekranı (çerçeve; Program, Takviye
// ve Randevular sekmeleri)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/permissions.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../models/trainer_client.dart';
import '../../providers/appointment/client_providers.dart';
import '../../providers/membership/members_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/user_avatar.dart';
import '../common/appointment_tile.dart';
import 'client_programs_tab.dart';
import 'client_supplement_plans_tab.dart';

class ClientDetailScreen extends ConsumerWidget {
  const ClientDetailScreen({super.key, required this.memberId});

  final String memberId;

  static const List<String> tabLabels = [
    'Program',
    'Takviye',
    'Ölçümler',
    'Randevular',
  ];
  static const String endLabel = 'Öğrenci ilişkisini sonlandır';

  Future<void> _end(
    BuildContext context,
    WidgetRef ref,
    TrainerClient link,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: endLabel,
      message:
          '${link.memberName} artık öğrenciniz olmayacak; programına, takviye '
          'planına ve ölçümlerine erişemeyeceksiniz.',
      confirmLabel: 'Sonlandır',
      isDestructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(clientsControllerProvider.notifier)
        .endRelationship(link.id);
    if (ok && context.mounted) {
      showAppMessage(context, 'Öğrenci ilişkisi sonlandırıldı.');
      // Üye artık öğrenci değildir; öğrenciler listesine dönülür.
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = ref.watch(clientLinkProvider(memberId));
    final canManage = ref
        .watch(permissionsProvider)
        .contains(Permissions.clientManageOwn);
    ref.listen(clientsControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final active = link.value;

    return DefaultTabController(
      length: tabLabels.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(Routes.trainerClientDetail.title),
          actions: [
            if (canManage &&
                active != null &&
                active.status == ClientStatus.active)
              PopupMenuButton<void>(
                itemBuilder: (_) => [
                  PopupMenuItem<void>(
                    onTap: () => _end(context, ref, active),
                    child: const Text(endLabel),
                  ),
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: AsyncValueView<TrainerClient?>(
            value: link,
            onRetry: () => ref.invalidate(clientLinkProvider(memberId)),
            // İlişkisi olmayan ya da sonlanmış üyenin ayrıntısı gösterilmez.
            isEmpty: (item) =>
                item == null || item.status != ClientStatus.active,
            empty: const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'Bu üye öğrenciniz değil',
            ),
            builder: (item) => Column(
              children: [
                _ClientHeader(link: item!),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final label in tabLabels) Tab(text: label)],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      // Bu üç sekmenin içeriği kendi modülünün promptunda
                      // yazılacak (P-9.3, P-10.3, P-11.3).
                      // P-9.3
                      ClientProgramsTab(memberId: memberId),
                      // P-10.3
                      ClientSupplementPlansTab(memberId: memberId),
                      const _PendingTab(label: 'Vücut ölçümleri'),
                      _AppointmentsTab(memberId: memberId),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Üst bölüm: öğrencinin adı, telefonu ve ilişkinin başlangıç tarihi. Ad ve
/// tarih ilişki kaydından, telefon üyenin `users` kaydından gelir; telefon
/// yalnızca `user.read_gym` yetkisi olan kullanıcıya gösterilir.
class _ClientHeader extends ConsumerWidget {
  const _ClientHeader({required this.link});

  final TrainerClient link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final canReadUser = ref
        .watch(permissionsProvider)
        .contains(Permissions.userReadGym);
    final phone = canReadUser
        ? ref.watch(gymMemberProvider(link.memberId)).value?.phone
        : null;
    return Padding(
      padding: const EdgeInsets.all(Spacing.screen),
      child: Row(
        children: [
          UserAvatar(name: link.memberName, radius: 28),
          const SizedBox(width: Spacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(link.memberName, style: theme.textTheme.titleLarge),
                if (phone != null)
                  Text(phone, style: theme.textTheme.bodyMedium),
                Text(
                  '${AppDateUtils.date(link.startedAt)} tarihinden beri '
                  'öğrenciniz',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// İçeriği sonraki kümelerde yazılacak sekmenin yer tutucusu.
class _PendingTab extends StatelessWidget {
  const _PendingTab({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.hourglass_empty,
      title: '$label bu sekmede gösterilecek',
    );
  }
}

/// Bu öğrenciyle geçmiş ve yaklaşan randevular, yeniden eskiye.
class _AppointmentsTab extends ConsumerWidget {
  const _AppointmentsTab({required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView<List<Appointment>>(
      value: ref.watch(clientAppointmentsProvider(memberId)),
      onRetry: () => ref.invalidate(clientAppointmentsProvider(memberId)),
      isEmpty: (items) => items.isEmpty,
      empty: const EmptyState(
        icon: Icons.event_busy_outlined,
        title: 'Bu öğrenciyle randevunuz yok',
      ),
      builder: (items) => ListView(
        padding: const EdgeInsets.all(Spacing.screen),
        children: [
          for (final appointment in items)
            AppointmentTile(
              appointment: appointment,
              title: AppDateUtils.date(appointment.startAt),
            ),
        ],
      ),
    );
  }
}
