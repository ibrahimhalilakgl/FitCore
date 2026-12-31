// P-8.5 – S24 Randevular (antrenör) ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/slot_utils.dart';
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../providers/appointment/trainer_appointments_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../common/appointment_tile.dart';

class TrainerAppointmentsScreen extends ConsumerWidget {
  const TrainerAppointmentsScreen({super.key});

  static const List<String> tabLabels = ['Talepler', 'Yaklaşan', 'Geçmiş'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Saati geçmiş bekleyen talepler ekranı bekletmeden reddedilir (BR-APT-12).
    ref.watch(expiredRequestsCleanupProvider);
    ref.listen(trainerAppointmentsControllerProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        showAppFailure(context, next.error!);
      }
    });
    final agenda = ref
        .watch(trainerAppointmentsProvider)
        .whenData((all) => SlotUtils.trainerAgenda(all, DateTime.now()));

    return DefaultTabController(
      length: tabLabels.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(Routes.trainerAppointments.title),
          bottom: TabBar(
            tabs: [for (final label in tabLabels) Tab(text: label)],
          ),
        ),
        body: SafeArea(
          child: AsyncValueView<TrainerAgenda>(
            value: agenda,
            onRetry: () => ref.invalidate(trainerAppointmentsProvider),
            builder: (data) => TabBarView(
              children: [
                _AppointmentList(
                  appointments: data.requests,
                  emptyTitle: 'Bekleyen randevu talebi yok',
                ),
                _AppointmentList(
                  appointments: data.upcoming,
                  emptyTitle: 'Yaklaşan randevunuz yok',
                ),
                _PastList(awaiting: data.awaitingOutcome, past: data.past),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppointmentList extends StatelessWidget {
  const _AppointmentList({
    required this.appointments,
    required this.emptyTitle,
  });

  final List<Appointment> appointments;
  final String emptyTitle;

  @override
  Widget build(BuildContext context) {
    if (appointments.isEmpty) {
      return EmptyState(icon: Icons.event_busy_outlined, title: emptyTitle);
    }
    return ListView(
      padding: const EdgeInsets.all(Spacing.screen),
      children: [
        for (final appointment in appointments)
          _TrainerAppointmentTile(appointment: appointment),
      ],
    );
  }
}

/// Geçmiş sekmesi: üstte saati geçmiş ama sonucu işaretlenmemiş onaylı
/// randevular, altında geçmiş randevular.
class _PastList extends StatelessWidget {
  const _PastList({required this.awaiting, required this.past});

  final List<Appointment> awaiting;
  final List<Appointment> past;

  @override
  Widget build(BuildContext context) {
    if (awaiting.isEmpty && past.isEmpty) {
      return const EmptyState(icon: Icons.history, title: 'Geçmiş randevu yok');
    }
    return ListView(
      padding: const EdgeInsets.all(Spacing.screen),
      children: [
        if (awaiting.isNotEmpty) ...[
          const SectionHeader(title: 'İşaretlenmeyi bekliyor'),
          for (final appointment in awaiting)
            _TrainerAppointmentTile(appointment: appointment),
          const SizedBox(height: Spacing.md),
        ],
        for (final appointment in past)
          _TrainerAppointmentTile(appointment: appointment),
      ],
    );
  }
}

/// Antrenörün gördüğü randevu satırı. Yalnızca durum şemasının antrenöre izin
/// verdiği geçişlerin düğmeleri gösterilir.
class _TrainerAppointmentTile extends ConsumerWidget {
  const _TrainerAppointmentTile({required this.appointment});

  final Appointment appointment;

  Future<void> _run(
    BuildContext context,
    Future<bool> Function() action,
    String message,
  ) async {
    final ok = await action();
    if (ok && context.mounted) showAppMessage(context, message);
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final note = await ConfirmDialog.showWithReason(
      context,
      title: 'Talebi reddet',
      message:
          '${appointment.memberName} adlı üyenin talebi reddedilecek ve saat '
          'yeniden boşalacak.',
      confirmLabel: AppStrings.reject,
      reasonLabel: 'Not ${AppStrings.optionalSuffix}',
      reasonValidator: AppointmentValidators.note,
      isDestructive: true,
    );
    if (note == null || !context.mounted) return;
    await _run(
      context,
      () => ref
          .read(trainerAppointmentsControllerProvider.notifier)
          .reject(appointment.id, note),
      'Talep reddedildi.',
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final reason = await ConfirmDialog.showWithReason(
      context,
      title: 'Randevuyu iptal et',
      message:
          '${appointment.memberName} ile randevunuz iptal edilecek; üyeye '
          'bildirim gidecek ve saat yeniden boşalacak.',
      confirmLabel: AppStrings.cancelAction,
      reasonLabel: 'İptal nedeni',
      reasonValidator: MembershipValidators.cancelReason,
      isDestructive: true,
    );
    if (reason == null || !context.mounted) return;
    await _run(
      context,
      () => ref
          .read(trainerAppointmentsControllerProvider.notifier)
          .cancel(appointment.id, reason),
      'Randevu iptal edildi.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = ref.watch(trainerAppointmentsControllerProvider).isLoading;
    final controller = ref.read(trainerAppointmentsControllerProvider.notifier);
    final now = DateTime.now();
    final isFuture = appointment.startAt.isAfter(now);
    // Saati geçmiş bekleyen talep onaylanmaz; ekran açılışında reddedilir.
    final allowed = appointment.status == AppointmentStatus.pending && !isFuture
        ? const <AppointmentStatus>{}
        : SlotUtils.allowedTransitions(
            appointment.status,
            AppointmentActor.trainer,
          );
    final canMark = SlotUtils.canMarkOutcome(appointment, now);

    return AppointmentTile(
      appointment: appointment,
      title: appointment.memberName,
      actions: [
        if (allowed.contains(AppointmentStatus.approved))
          FilledButton(
            onPressed: isBusy
                ? null
                : () => _run(
                    context,
                    () => controller.approve(appointment.id),
                    'Randevu onaylandı.',
                  ),
            child: const Text(AppStrings.approve),
          ),
        if (allowed.contains(AppointmentStatus.rejected))
          OutlinedButton(
            onPressed: isBusy ? null : () => _reject(context, ref),
            child: const Text(AppStrings.reject),
          ),
        // BR-APT-11: sonuç yalnızca başlangıç saati geldiyse işaretlenir.
        if (canMark && allowed.contains(AppointmentStatus.completed))
          FilledButton(
            onPressed: isBusy
                ? null
                : () => _run(
                    context,
                    () => controller.markCompleted(appointment.id),
                    'Randevu tamamlandı olarak işaretlendi.',
                  ),
            child: Text(AppointmentStatus.completed.label),
          ),
        if (canMark && allowed.contains(AppointmentStatus.noShow))
          OutlinedButton(
            onPressed: isBusy
                ? null
                : () => _run(
                    context,
                    () => controller.markNoShow(appointment.id),
                    'Randevu gelmedi olarak işaretlendi.',
                  ),
            child: Text(AppointmentStatus.noShow.label),
          ),
        // Yaklaşan onaylı randevu iptal edilebilir.
        if (isFuture && allowed.contains(AppointmentStatus.cancelled))
          OutlinedButton(
            onPressed: isBusy ? null : () => _cancel(context, ref),
            child: const Text(AppStrings.cancelAction),
          ),
      ],
    );
  }
}
