// P-8.2 – S23 Müsaitlik ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/errors/failure_mapper.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/gym_rules.dart';
import '../../core/utils/slot_utils.dart';
import '../../models/trainer_availability.dart';
import '../../providers/appointment/availability_providers.dart';
import '../../providers/user/user_providers.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_chip.dart';

class AvailabilityScreen extends ConsumerWidget {
  const AvailabilityScreen({super.key});

  static const String addLabel = 'Aralık ekle';

  static Future<void> _openForm(
    BuildContext context, [
    TrainerAvailability? availability,
  ]) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AvailabilityFormSheet(availability: availability),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availability = ref.watch(myAvailabilityProvider);
    final sessionMinutes = ref.watch(
      currentGymProvider.select(
        (gym) => gym.value?.settings.sessionDurationMinutes,
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(Routes.trainerAvailability.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text(addLabel),
      ),
      body: SafeArea(
        child: AsyncValueView<List<TrainerAvailability>>(
          value: availability,
          onRetry: () => ref.invalidate(myAvailabilityProvider),
          isEmpty: (items) => items.isEmpty,
          empty: EmptyState(
            icon: Icons.schedule_outlined,
            title: 'Müsaitlik tanımlamadınız',
            description:
                'Üyelerin randevu isteyebilmesi için müsait olduğunuz saatleri '
                'ekleyin.',
            actionLabel: addLabel,
            onAction: () => _openForm(context),
          ),
          builder: (items) => ListView(
            padding: const EdgeInsets.fromLTRB(
              Spacing.screen,
              Spacing.screen,
              Spacing.screen,
              88,
            ),
            children: [
              if (sessionMinutes != null) ...[
                InfoBanner(
                  message:
                      'Randevular $sessionMinutes dakikalık dilimler hâlinde '
                      'açılır.',
                ),
                const SizedBox(height: Spacing.md),
              ],
              // Haftanın yedi günü başlık; her günün altında aralıkları.
              for (var weekday = 1; weekday <= 7; weekday++)
                _DaySection(
                  weekday: weekday,
                  ranges: [
                    for (final item in items)
                      if (item.weekday == weekday) item,
                  ],
                  onTap: (item) => _openForm(context, item),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.weekday,
    required this.ranges,
    required this.onTap,
  });

  final int weekday;
  final List<TrainerAvailability> ranges;
  final ValueChanged<TrainerAvailability> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: Spacing.md),
          child: Text(
            AppointmentValidators.weekdayLabel(weekday),
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (ranges.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
            child: Text(
              'Müsait değil',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final range in ranges)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const Icon(Icons.schedule_outlined),
            title: Text('${range.startTime}–${range.endTime}'),
            trailing: range.isActive
                ? const Icon(Icons.chevron_right)
                : const StatusChip(label: 'Kapalı', tone: StatusTone.neutral),
            onTap: () => onTap(range),
          ),
        const Divider(height: Spacing.sm),
      ],
    );
  }
}

/// Aralık ekleme ve düzenleme alt sayfası: gün, başlangıç, bitiş, etkin.
class AvailabilityFormSheet extends ConsumerStatefulWidget {
  const AvailabilityFormSheet({super.key, this.availability});

  /// Düzenlenen aralık; yeni aralıkta null.
  final TrainerAvailability? availability;

  @override
  ConsumerState<AvailabilityFormSheet> createState() =>
      _AvailabilityFormSheetState();
}

class _AvailabilityFormSheetState extends ConsumerState<AvailabilityFormSheet> {
  late int _weekday = widget.availability?.weekday ?? 1;
  late String _start = widget.availability?.startTime ?? '09:00';
  late String _end = widget.availability?.endTime ?? '17:00';
  late bool _isActive = widget.availability?.isActive ?? true;
  String? _error;

  Future<void> _pickTime({required bool isStart}) async {
    final minutes = GymSettingsRules.minutesOf(isStart ? _start : _end) ?? 0;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    final text = GymSettingsRules.timeText(picked.hour, picked.minute);
    setState(() {
      if (isStart) {
        _start = text;
      } else {
        _end = text;
      }
    });
  }

  /// İşlem başarısızsa hatayı alt sayfanın içinde gösterir.
  void _showError() {
    final error = ref.read(availabilityControllerProvider).error;
    setState(() => _error = mapFailure(error ?? '').message);
  }

  Future<void> _save() async {
    setState(() => _error = null);
    final ok = await ref
        .read(availabilityControllerProvider.notifier)
        .save(
          id: widget.availability?.id,
          weekday: _weekday,
          startTime: _start,
          endTime: _end,
          isActive: _isActive,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Müsaitlik kaydedildi.');
    } else {
      _showError();
    }
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Aralığı sil',
      message:
          'Bu aralıktaki boş saatler artık üyelere gösterilmez. Alınmış '
          'randevular etkilenmez.',
      confirmLabel: 'Sil',
      isDestructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(availabilityControllerProvider.notifier)
        .delete(widget.availability!.id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Aralık silindi.');
    } else {
      _showError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(availabilityControllerProvider).isLoading;
    final isEditing = widget.availability != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEditing ? 'Aralığı düzenle' : AvailabilityScreen.addLabel,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: Spacing.lg),
            AppDropdown<int>(
              label: 'Gün',
              value: _weekday,
              items: {
                for (var weekday = 1; weekday <= 7; weekday++)
                  weekday: AppointmentValidators.weekdayLabel(weekday),
              },
              onChanged: (value) => setState(() => _weekday = value ?? 1),
              enabled: !isSaving,
            ),
            const SizedBox(height: Spacing.md),
            Row(
              children: [
                Expanded(
                  child: _TimeButton(
                    label: 'Başlangıç',
                    time: _start,
                    onPressed: isSaving ? null : () => _pickTime(isStart: true),
                  ),
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: _TimeButton(
                    label: 'Bitiş',
                    time: _end,
                    onPressed: isSaving
                        ? null
                        : () => _pickTime(isStart: false),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Etkin'),
              subtitle: const Text(
                'Kapalı aralıkta yeni randevu saati açılmaz.',
              ),
              value: _isActive,
              onChanged: isSaving
                  ? null
                  : (value) => setState(() => _isActive = value),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: Spacing.sm),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: Spacing.sm),
            PrimaryButton(
              label: AppStrings.save,
              isLoading: isSaving,
              onPressed: _save,
            ),
            if (isEditing) ...[
              const SizedBox(height: Spacing.sm),
              SecondaryButton(
                label: 'Sil',
                icon: Icons.delete_outline,
                onPressed: isSaving ? null : _delete,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Saat seçen düğme: üstünde etiketi, içinde seçili saat.
class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.time,
    required this.onPressed,
  });

  final String label;
  final String time;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(time),
      ),
    );
  }
}
