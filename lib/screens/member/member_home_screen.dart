// P-13.2, P-14.1 – S10 Üye ana sayfası
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/visit_utils.dart';
import '../../models/announcement.dart';
import '../../models/app_user.dart';
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../models/gym.dart';
import '../../models/membership.dart';
import '../../providers/appointment/member_appointments_providers.dart';
import '../../providers/dashboard/home_providers.dart';
import '../../providers/membership/my_membership_providers.dart';
import '../../providers/notification/announcement_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../providers/workout/program_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/dashboard_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_chip.dart';
import '../common/appointment_tile.dart' show appointmentStatusTone;
import '../gym/check_in_screen.dart' show occupancyTone;
import '../gym/members_screen.dart' show memberStatusTone;

/// Karşılama metni: "Merhaba, {ad}" (ad soyadın ilk sözcüğü).
String greetingFor(String fullName) {
  final first = fullName.trim().split(RegExp(r'\s+')).first;
  return first.isEmpty ? 'Merhaba' : 'Merhaba, $first';
}

class MemberHomeScreen extends ConsumerWidget {
  const MemberHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gymName = ref.watch(
      currentGymProvider.select((gym) => gym.value?.name),
    );
    return Scaffold(
      appBar: AppBar(
        // Üst çubuk: salonun adı ve zil rozeti.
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
          builder: (user) => user!.gymId == null
              ? const _NoGymView()
              : _MemberDashboard(user: user),
        ),
      ),
    );
  }
}

/// Salonu olmayan üye: kartlar yerine salon seçme çağrısı.
class _NoGymView extends StatelessWidget {
  const _NoGymView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Spacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyState(
              icon: Icons.storefront_outlined,
              title: 'Henüz bir salona bağlı değilsiniz',
              description: 'Salonunuzu seçerek başlayın.',
              actionLabel: 'Salon seç',
              onAction: () => context.push(Routes.gymList.location()),
            ),
            TextButton(
              onPressed: () => context.push(Routes.gymApplication.location()),
              child: const Text(
                'Salon sahibi misiniz? Salon başvurusu yapın',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberDashboard extends ConsumerWidget {
  const _MemberDashboard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    final gym = ref.watch(currentGymProvider);
    final modules = gym.value?.settings.modules;
    // BR-DSH-02: hedef ekranını açamayan kullanıcıya kart gösterilmez.
    bool canOpen(AppRoute route) => route.isOpenTo(permissions);

    return ListView(
      padding: const EdgeInsets.all(Spacing.screen),
      children: [
        if (gym.value?.status == GymStatus.suspended) ...[
          const SuspendedGymBanner(),
          const SizedBox(height: Spacing.lg),
        ],
        Text(
          greetingFor(user.fullName),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: Spacing.lg),
        DashboardGrid(
          children: [
            if (canOpen(Routes.membership))
              AsyncDashboardCard<Membership?>(
                title: 'Üyelik',
                icon: Icons.card_membership_outlined,
                value: ref.watch(myCurrentMembershipProvider),
                onRetry: () => ref.invalidate(myMembershipsProvider),
                onTap: () => context.push(Routes.membership.location()),
                builder: (membership) => MembershipSummary(membership),
              ),
            if (canOpen(Routes.memberQr))
              PrimaryButton(
                label: 'QR kodum',
                icon: Icons.qr_code_2,
                onPressed: () => context.go(Routes.memberQr.location()),
              ),
            AsyncDashboardCard<Gym?>(
              title: 'Doluluk',
              icon: Icons.groups_outlined,
              value: gym,
              onRetry: () => ref.invalidate(currentGymProvider),
              builder: (gym) => OccupancySummary(gym),
            ),
            // Salonun kapattığı modülün kartı gösterilmez.
            // BR-GYM-13
            if (canOpen(Routes.memberAppointments) &&
                (modules?.ptAppointments ?? true))
              AsyncDashboardCard<Appointment?>(
                title: 'Sıradaki randevu',
                icon: Icons.event_outlined,
                value: ref.watch(myNextAppointmentProvider),
                onRetry: () => ref.invalidate(myAppointmentsProvider),
                onTap: () => context.go(Routes.memberAppointments.location()),
                builder: (appointment) => appointment == null
                    ? const DashboardNote('Yaklaşan randevunuz yok')
                    : AppointmentSummary(
                        name: appointment.trainerName,
                        appointment: appointment,
                      ),
              ),
            if (canOpen(Routes.memberProgram))
              AsyncDashboardCard<TodaysWorkout?>(
                title: 'Bugünün antrenmanı',
                icon: Icons.fitness_center,
                value: ref.watch(todaysWorkoutProvider),
                onRetry: () => ref.invalidate(myActiveProgramProvider),
                onTap: () => context.go(Routes.memberProgram.location()),
                builder: (workout) => workout == null
                    ? const DashboardNote('Etkin programınız yok')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DashboardValue(workout.dayTitle),
                          DashboardNote('${workout.exerciseCount} egzersiz'),
                        ],
                      ),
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
    );
  }
}

/// Üyelik kartının içeriği: paket, kalan gün ve durum etiketi.
class MembershipSummary extends StatelessWidget {
  const MembershipSummary(this.membership, {super.key});

  final Membership? membership;

  static const String noMembershipMessage =
      'Etkin üyeliğiniz yok. Üyelik için salon yönetimine başvurun.';

  @override
  Widget build(BuildContext context) {
    final current = membership;
    if (current == null) return const DashboardNote(noMembershipMessage);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final status = MembershipUtils.displayStatus([current], now);
    // Bitişe 7 gün ya da az kaldıysa kalan gün uyarı rengiyle yazılır.
    final warning = MembershipUtils.isExpiringSoon(current, now)
        ? ThemeColors.status(StatusTone.warning, theme.brightness)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardValue(current.packageName),
        const SizedBox(height: Spacing.xs),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusChip(label: status.label, tone: memberStatusTone(status)),
            if (warning == null)
              DashboardNote(MembershipUtils.remainingLabel(current, now))
            else
              Container(
                key: const ValueKey('expiring-soon'),
                padding: const EdgeInsets.symmetric(
                  horizontal: Spacing.sm,
                  vertical: Spacing.xs,
                ),
                decoration: BoxDecoration(
                  color: warning.background,
                  borderRadius: BorderRadius.circular(Spacing.sm),
                ),
                child: Text(
                  MembershipUtils.remainingLabel(current, now),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: warning.foreground,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Doluluk kartının içeriği: içerideki kişi / kapasite ve doluluk etiketi.
class OccupancySummary extends StatelessWidget {
  const OccupancySummary(this.gym, {super.key});

  final Gym? gym;

  @override
  Widget build(BuildContext context) {
    final current = gym;
    if (current == null) return const DashboardNote(AppStrings.errorNotFound);
    final capacity = current.settings.capacity;
    final level = VisitUtils.occupancyLevel(current.currentOccupancy, capacity);
    return Wrap(
      spacing: Spacing.md,
      runSpacing: Spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DashboardValue(
          Formatters.occupancy(current.currentOccupancy, capacity),
        ),
        StatusChip(label: level.label, tone: occupancyTone(level)),
      ],
    );
  }
}

/// Randevu kartının içeriği: karşı tarafın adı, gün ve saat, durum etiketi.
class AppointmentSummary extends StatelessWidget {
  const AppointmentSummary({
    super.key,
    required this.name,
    required this.appointment,
  });

  final String name;
  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardValue(name),
        const SizedBox(height: Spacing.xs),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DashboardNote(AppDateUtils.dayTime(appointment.startAt)),
            StatusChip(
              label: appointment.status.label,
              tone: appointmentStatusTone(appointment.status),
            ),
          ],
        ),
      ],
    );
  }
}

/// Son duyuru kartının içeriği: en yeni duyurunun başlığı ve yayın tarihi.
class AnnouncementSummary extends StatelessWidget {
  const AnnouncementSummary(this.announcement, {super.key});

  final Announcement? announcement;

  @override
  Widget build(BuildContext context) {
    final latest = announcement;
    if (latest == null) return const DashboardNote('Henüz duyuru yok');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardValue(latest.title),
        DashboardNote(AppDateUtils.date(latest.publishedAt)),
      ],
    );
  }
}
