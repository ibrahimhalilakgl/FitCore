// P-13.3 – S22 Antrenör ana sayfası
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../models/announcement.dart';
import '../../models/app_user.dart';
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../providers/appointment/availability_providers.dart';
import '../../providers/appointment/trainer_appointments_providers.dart';
import '../../providers/dashboard/home_providers.dart';
import '../../providers/dashboard/trainer_home_providers.dart';
import '../../providers/notification/announcement_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../repositories/trainer_review_repository.dart' show RatingSummary;
import '../../widgets/async_value_view.dart';
import '../../widgets/dashboard_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/notification_bell.dart';
import '../member/member_home_screen.dart'
    show AnnouncementSummary, greetingFor;

class TrainerHomeScreen extends ConsumerWidget {
  const TrainerHomeScreen({super.key});

  static const String noAvailabilityMessage =
      'Müsaitlik saatlerinizi tanımlayın; üyeler ancak o zaman randevu '
      'isteyebilir.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gymName = ref.watch(
      currentGymProvider.select((gym) => gym.value?.name),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(gymName ?? AppStrings.appName),
        actions: const [NotificationBell()],
      ),
      body: SafeArea(
        child: AsyncValueView<AppUser?>(
          value: ref.watch(currentUserProvider),
          onRetry: () => ref.invalidate(currentUserProvider),
          isEmpty: (user) => user == null,
          empty: const EmptyState(
            icon: Icons.person_off_outlined,
            title: 'Oturum bilgisi alınamadı',
          ),
          builder: (user) => _TrainerDashboard(user: user!),
        ),
      ),
    );
  }
}

class _TrainerDashboard extends ConsumerWidget {
  const _TrainerDashboard({required this.user});

  final AppUser user;

  /// Sayım kartlarını yeniler (aşağı çekince).
  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(trainerPendingRequestCountProvider)
      ..invalidate(trainerActiveClientCountProvider)
      ..invalidate(myRatingSummaryProvider);
    await ref
        .read(trainerActiveClientCountProvider.future)
        .catchError((_) => 0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    final gym = ref.watch(currentGymProvider).value;
    // BR-DSH-02: hedef ekranını açamayan kullanıcıya kart gösterilmez; salonun
    // kapattığı modülün kartları da gösterilmez.
    final canAppointments =
        Routes.trainerAppointments.isOpenTo(permissions) &&
        (gym?.settings.modules.ptAppointments ?? true);
    final availability = ref.watch(myAvailabilityProvider);
    final needsAvailability =
        Routes.trainerAvailability.isOpenTo(permissions) &&
        availability.hasValue &&
        availability.requireValue.isEmpty;
    void openAppointments() =>
        context.go(Routes.trainerAppointments.location());

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        padding: const EdgeInsets.all(Spacing.screen),
        children: [
          if (gym?.status == GymStatus.suspended) ...[
            const SuspendedGymBanner(),
            const SizedBox(height: Spacing.lg),
          ],
          if (needsAvailability) ...[
            InfoBanner(
              message: TrainerHomeScreen.noAvailabilityMessage,
              action: TextButton(
                onPressed: () =>
                    context.push(Routes.trainerAvailability.location()),
                child: Text(Routes.trainerAvailability.title),
              ),
            ),
            const SizedBox(height: Spacing.lg),
          ],
          Text(
            greetingFor(user.fullName),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: Spacing.lg),
          DashboardGrid(
            children: [
              if (canAppointments)
                AsyncDashboardCard<List<Appointment>>(
                  title: 'Bugünkü randevular',
                  icon: Icons.today_outlined,
                  value: ref.watch(trainerTodayAppointmentsProvider),
                  onRetry: () => ref.invalidate(trainerAppointmentsProvider),
                  onTap: openAppointments,
                  builder: (items) => TodayAppointmentsSummary(items),
                ),
              if (canAppointments)
                AsyncDashboardCard<int>(
                  title: 'Bekleyen talepler',
                  icon: Icons.mark_email_unread_outlined,
                  value: ref.watch(trainerPendingRequestCountProvider),
                  onRetry: () =>
                      ref.invalidate(trainerPendingRequestCountProvider),
                  onTap: openAppointments,
                  builder: (count) => DashboardValue('$count'),
                ),
              if (Routes.trainerClients.isOpenTo(permissions))
                AsyncDashboardCard<int>(
                  title: 'Etkin öğrenciler',
                  icon: Icons.groups_outlined,
                  value: ref.watch(trainerActiveClientCountProvider),
                  onRetry: () =>
                      ref.invalidate(trainerActiveClientCountProvider),
                  onTap: () => context.go(Routes.trainerClients.location()),
                  builder: (count) => DashboardValue('$count'),
                ),
              AsyncDashboardCard<RatingSummary>(
                title: 'Puanım',
                icon: Icons.star_outline,
                value: ref.watch(myRatingSummaryProvider),
                onRetry: () => ref.invalidate(myRatingSummaryProvider),
                builder: (rating) => RatingSummaryView(rating),
              ),
              if (canAppointments)
                AsyncDashboardCard<int>(
                  title: 'İşaretlenmeyi bekleyenler',
                  icon: Icons.fact_check_outlined,
                  value: ref.watch(trainerAwaitingOutcomeCountProvider),
                  onRetry: () => ref.invalidate(trainerAppointmentsProvider),
                  onTap: openAppointments,
                  builder: (count) => DashboardValue('$count'),
                ),
              AsyncDashboardCard<Announcement?>(
                title: 'Son duyuru',
                icon: Icons.campaign_outlined,
                value: ref.watch(latestAnnouncementProvider),
                onRetry: () => ref.invalidate(announcementsProvider),
                onTap: () => context.push(Routes.announcements.location()),
                builder: (announcement) => AnnouncementSummary(announcement),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bugünün onaylı randevuları: saat ve üye adı, saat sırasıyla.
class TodayAppointmentsSummary extends StatelessWidget {
  const TodayAppointmentsSummary(this.appointments, {super.key});

  final List<Appointment> appointments;

  @override
  Widget build(BuildContext context) {
    if (appointments.isEmpty) {
      return const DashboardNote('Bugün onaylı randevunuz yok');
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final appointment in appointments)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.xs),
            child: Row(
              children: [
                Text(
                  AppDateUtils.time(appointment.startAt),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: Text(
                    appointment.memberName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Puan kartının içeriği: ortalama (bir ondalık basamak) ve değerlendirme
/// sayısı.
class RatingSummaryView extends StatelessWidget {
  const RatingSummaryView(this.rating, {super.key});

  final RatingSummary rating;

  /// 4.333 → "4,3"
  static String averageText(double average) =>
      average.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    if (rating.count == 0) {
      return const DashboardNote('Henüz değerlendirme yok');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardValue(averageText(rating.average)),
        DashboardNote('${rating.count} değerlendirme'),
      ],
    );
  }
}
