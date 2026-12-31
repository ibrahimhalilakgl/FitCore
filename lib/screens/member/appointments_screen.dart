// P-8.6 – S18 Randevularım ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/slot_utils.dart';
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../providers/appointment/member_appointments_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../common/appointment_tile.dart';

class MemberAppointmentsScreen extends ConsumerWidget {
  const MemberAppointmentsScreen({super.key});

  static const List<String> tabLabels = ['Yaklaşan', 'Geçmiş'];
  static const String cancelWindowPassedLabel = 'İptal süresi doldu';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(memberAppointmentsControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final agenda = ref
        .watch(myAppointmentsProvider)
        .whenData((all) => SlotUtils.memberAgenda(all, DateTime.now()));

    return DefaultTabController(
      length: tabLabels.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(Routes.memberAppointments.title),
          bottom: TabBar(
            tabs: [for (final label in tabLabels) Tab(text: label)],
          ),
        ),
        body: SafeArea(
          child: AsyncValueView<MemberAgenda>(
            value: agenda,
            onRetry: () => ref.invalidate(myAppointmentsProvider),
            builder: (data) => TabBarView(
              children: [
                if (data.upcoming.isEmpty)
                  EmptyState(
                    icon: Icons.event_available_outlined,
                    title: 'Yaklaşan randevunuz yok',
                    actionLabel: 'Antrenör bul',
                    onAction: () => context.push(Routes.trainerList.path),
                  )
                else
                  _List(appointments: data.upcoming),
                if (data.past.isEmpty)
                  const EmptyState(
                    icon: Icons.history,
                    title: 'Geçmiş randevunuz yok',
                  )
                else
                  _List(appointments: data.past),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.appointments});

  final List<Appointment> appointments;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(Spacing.screen),
      children: [
        for (final appointment in appointments)
          _MemberAppointmentTile(appointment: appointment),
      ],
    );
  }
}

/// Üyenin gördüğü randevu satırı: yaklaşan randevuda "İptal et"; iptal süresi
/// geçmişse düğme yerine "İptal süresi doldu" notu.
class _MemberAppointmentTile extends ConsumerWidget {
  const _MemberAppointmentTile({required this.appointment});

  final Appointment appointment;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final reason = await ConfirmDialog.showWithReason(
      context,
      title: 'Randevuyu iptal et',
      message:
          '${appointment.trainerName} ile randevunuz iptal edilecek; '
          'antrenöre bildirim gidecek.',
      confirmLabel: AppStrings.cancelAction,
      reasonLabel: 'Neden ${AppStrings.optionalSuffix}',
      reasonValidator: AppointmentValidators.note,
      isDestructive: true,
    );
    if (reason == null) return;
    final ok = await ref
        .read(memberAppointmentsControllerProvider.notifier)
        .cancel(appointment.id, reason);
    if (ok && context.mounted) showAppMessage(context, 'Randevu iptal edildi.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = ref.watch(memberAppointmentsControllerProvider).isLoading;
    final cancelHours = ref.watch(cancelHoursProvider);
    final now = DateTime.now();
    final isOpen = SlotUtils.isOpen(appointment, now);
    final mayCancel = SlotUtils.allowedTransitions(
      appointment.status,
      AppointmentActor.member,
    ).contains(AppointmentStatus.cancelled);
    // BR-APT-10: iptal süresi geçtiyse düğme gösterilmez.
    final withinWindow =
        cancelHours != null &&
        SlotUtils.canMemberCancel(appointment, cancelHours, now);

    return AppointmentTile(
      appointment: appointment,
      title: appointment.trainerName,
      footnote: isOpen && mayCancel && cancelHours != null && !withinWindow
          ? MemberAppointmentsScreen.cancelWindowPassedLabel
          : null,
      actions: [
        if (isOpen && mayCancel && withinWindow)
          OutlinedButton(
            onPressed: isBusy ? null : () => _cancel(context, ref),
            child: const Text(AppStrings.cancelAction),
          ),
      ],
    );
  }
}
