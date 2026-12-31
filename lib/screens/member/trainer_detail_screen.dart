// P-8.3, P-8.4 – S17 Antrenör detayı ve randevu alma ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/membership_utils.dart';
import '../../core/utils/slot_utils.dart';
import '../../models/trainer_profile.dart';
import '../../core/errors/failure_mapper.dart';
import '../../providers/appointment/appointment_request_controller.dart';
import '../../providers/appointment/availability_providers.dart';
import '../../providers/appointment/trainer_browse_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/user_avatar.dart';
import 'trainers_screen.dart';

class TrainerDetailScreen extends ConsumerWidget {
  const TrainerDetailScreen({super.key, required this.trainerId});

  final String trainerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Üyeler antrenörün `users` kaydını okuyamaz; ad ve tanıtım bilgileri
    // `trainer_profiles` kaydından gelir.
    final profile = ref.watch(trainerProfileProvider(trainerId));
    return Scaffold(
      appBar: AppBar(
        title: Text(profile.value?.fullName ?? Routes.trainerDetail.title),
      ),
      body: SafeArea(
        child: AsyncValueView<TrainerProfile?>(
          value: profile,
          onRetry: () => ref.invalidate(trainerProfileProvider(trainerId)),
          isEmpty: (item) => item == null || !item.isActive,
          empty: const EmptyState(
            icon: Icons.person_off_outlined,
            title: AppStrings.errorNotFound,
          ),
          builder: (item) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.screen),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileHeader(trainer: item!),
                    const SizedBox(height: Spacing.xl),
                    const SectionHeader(title: 'Randevu al'),
                    const SizedBox(height: Spacing.sm),
                    BookingSection(
                      trainer: item,
                      // P-8.4: saat seçilince onay alt sayfası açılır.
                      onSlotSelected: (slot) => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) =>
                            BookingConfirmSheet(trainer: item, slot: slot),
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

/// Profil: ad, deneyim yılı, tanıtım yazısı ve uzmanlık alanları.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.trainer});

  final TrainerProfile trainer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bio = trainer.bio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            UserAvatar(name: trainer.fullName, radius: 28),
            const SizedBox(width: Spacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trainer.fullName, style: theme.textTheme.titleLarge),
                  Text(
                    '${trainer.experienceYears} yıl deneyim',
                    style: theme.textTheme.bodyMedium,
                  ),
                  // Etiket adın altındadır; dar ekranda adın yanına sığmaz.
                  if (!trainer.isAcceptingClients)
                    const Padding(
                      padding: EdgeInsets.only(top: Spacing.xs),
                      child: StatusChip(
                        label: MemberTrainersScreen.notAcceptingLabel,
                        tone: StatusTone.neutral,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (bio != null) ...[const SizedBox(height: Spacing.lg), Text(bio)],
        if (trainer.specialties.isNotEmpty) ...[
          const SizedBox(height: Spacing.md),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.xs,
            children: [
              for (final specialty in trainer.specialties)
                Chip(label: Text(specialty.label)),
            ],
          ),
        ],
      ],
    );
  }
}

/// Randevu alma bölümü: 14 günlük gün seçici ve seçilen günün boş saatleri.
class BookingSection extends ConsumerStatefulWidget {
  const BookingSection({super.key, required this.trainer, this.onSlotSelected});

  static const String noMembershipMessage =
      'Randevu isteyebilmek için geçerli bir üyeliğiniz olmalı.';
  static const String noSlotsMessage = 'Bu gün için boş saat yok.';

  final TrainerProfile trainer;

  /// Bir saat seçildiğinde çağrılır; verilmezse saatler yalnızca gösterilir.
  final ValueChanged<TimeSlot>? onSlotSelected;

  @override
  ConsumerState<BookingSection> createState() => _BookingSectionState();
}

class _BookingSectionState extends ConsumerState<BookingSection> {
  /// Seçili gün: bugünden itibaren kaçıncı gün (0 = bugün).
  int _dayOffset = 0;

  @override
  Widget build(BuildContext context) {
    final membership = ref.watch(myValidMembershipProvider);
    return AsyncValueView(
      value: membership,
      onRetry: () {},
      builder: (valid) {
        // BR-APT-03: geçerli üyeliği olmayan üye saatleri görmez.
        if (valid == null) {
          return const InfoBanner(
            message: BookingSection.noMembershipMessage,
            tone: StatusTone.warning,
          );
        }
        final today = MembershipUtils.startOfDay(DateTime.now());
        final day = DateTime(today.year, today.month, today.day + _dayOffset);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bugünden başlayan 14 günlük yatay gün seçici (BR-APT-02).
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (
                    var offset = 0;
                    offset < SlotUtils.bookingWindowDays;
                    offset++
                  )
                    Padding(
                      padding: const EdgeInsets.only(right: Spacing.sm),
                      child: ChoiceChip(
                        label: Text(
                          offset == 0
                              ? 'Bugün'
                              : AppDateUtils.dayChip(
                                  DateTime(
                                    today.year,
                                    today.month,
                                    today.day + offset,
                                  ),
                                ),
                        ),
                        selected: offset == _dayOffset,
                        onSelected: (_) => setState(() => _dayOffset = offset),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Spacing.md),
            _DaySlots(
              trainer: widget.trainer,
              day: day,
              onSlotSelected: widget.onSlotSelected,
            ),
          ],
        );
      },
    );
  }
}

/// Seçilen günün boş saatleri: müsaitlikten üretilir, dolu saatler çıkarılır.
class _DaySlots extends ConsumerWidget {
  const _DaySlots({
    required this.trainer,
    required this.day,
    required this.onSlotSelected,
  });

  final TrainerProfile trainer;
  final DateTime day;
  final ValueChanged<TimeSlot>? onSlotSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final availability = ref.watch(trainerAvailabilityProvider(trainer.id));
    final taken = ref.watch(
      takenSlotKeysProvider((trainerId: trainer.id, day: day)),
    );
    // Ders süresi salon ayarından alınır.
    final sessionMinutes = ref.watch(
      currentGymProvider.select(
        (gym) => gym.value?.settings.sessionDurationMinutes,
      ),
    );
    // İki akış da gelmeden saat üretilmez; dolu saat boş görünmemelidir.
    final AsyncValue<List<TimeSlot>> slots;
    if (availability.hasError && !availability.isLoading) {
      slots = AsyncError(availability.error!, StackTrace.empty);
    } else if (taken.hasError && !taken.isLoading) {
      slots = AsyncError(taken.error!, StackTrace.empty);
    } else if (!availability.hasValue ||
        !taken.hasValue ||
        sessionMinutes == null) {
      slots = const AsyncLoading();
    } else {
      slots = AsyncData(
        SlotUtils.generateSlots(
          date: day,
          availabilities: availability.requireValue,
          sessionMinutes: sessionMinutes,
          takenSlotKeys: taken.requireValue,
          now: DateTime.now(),
        ),
      );
    }
    return AsyncValueView<List<TimeSlot>>(
      value: slots,
      onRetry: () {
        ref.invalidate(trainerAvailabilityProvider(trainer.id));
        ref.invalidate(
          takenSlotKeysProvider((trainerId: trainer.id, day: day)),
        );
      },
      isEmpty: (items) => items.isEmpty,
      empty: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
        child: Text(
          BookingSection.noSlotsMessage,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      builder: (items) => Wrap(
        spacing: Spacing.sm,
        runSpacing: Spacing.sm,
        children: [
          for (final slot in items)
            OutlinedButton(
              onPressed: onSlotSelected == null
                  ? null
                  : () => onSlotSelected!(slot),
              child: Text(AppDateUtils.time(slot.startAt)),
            ),
        ],
      ),
    );
  }
}

// P-8.4
/// Randevu talebinin onay alt sayfası: gün, saat, süre ve isteğe bağlı not.
class BookingConfirmSheet extends ConsumerStatefulWidget {
  const BookingConfirmSheet({
    super.key,
    required this.trainer,
    required this.slot,
  });

  static const String submitLabel = 'Randevu iste';

  final TrainerProfile trainer;
  final TimeSlot slot;

  @override
  ConsumerState<BookingConfirmSheet> createState() =>
      _BookingConfirmSheetState();
}

class _BookingConfirmSheetState extends ConsumerState<BookingConfirmSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(appointmentRequestControllerProvider.notifier)
        .request(trainer: widget.trainer, slot: widget.slot, note: _note.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Randevu talebiniz antrenöre gönderildi.');
    } else {
      // Hata (ör. "Bu saat az önce doldu…") alt sayfanın içinde gösterilir.
      final error = ref.read(appointmentRequestControllerProvider).error;
      setState(() => _error = mapFailure(error ?? '').message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slot = widget.slot;
    final isSaving = ref.watch(appointmentRequestControllerProvider).isLoading;
    final minutes = slot.endAt.difference(slot.startAt).inMinutes;
    final rows = <(String, String)>[
      ('Antrenör', widget.trainer.fullName),
      ('Gün', AppDateUtils.date(slot.startAt)),
      (
        'Saat',
        '${AppDateUtils.time(slot.startAt)}–${AppDateUtils.time(slot.endAt)}',
      ),
      ('Süre', '$minutes dakika'),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                BookingConfirmSheet.submitLabel,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Spacing.md),
              for (final (label, value) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(
                          label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Expanded(child: Text(value)),
                    ],
                  ),
                ),
              const SizedBox(height: Spacing.md),
              AppTextField(
                label: 'Not',
                controller: _note,
                validator: AppointmentValidators.note,
                maxLines: 2,
                isOptional: true,
                enabled: !isSaving,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.sm),
                  child: Text(
                    _error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: Spacing.lg),
              PrimaryButton(
                label: BookingConfirmSheet.submitLabel,
                isLoading: isSaving,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
