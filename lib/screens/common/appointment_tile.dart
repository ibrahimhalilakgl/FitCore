// P-8.5 – Randevu satırı
import 'package:material_ui/material_ui.dart';

import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../models/appointment.dart';
import '../../models/enums.dart';
import '../../widgets/status_chip.dart';

/// Randevu durumunun etiket rengi (docs/05, Bölüm 2).
StatusTone appointmentStatusTone(AppointmentStatus status) {
  return switch (status) {
    AppointmentStatus.pending => StatusTone.warning,
    AppointmentStatus.approved => StatusTone.positive,
    AppointmentStatus.completed => StatusTone.info,
    AppointmentStatus.rejected => StatusTone.negative,
    AppointmentStatus.noShow => StatusTone.negative,
    AppointmentStatus.cancelled => StatusTone.neutral,
  };
}

/// Bir randevu: karşı tarafın adı, gün ve saat, durum etiketi, varsa notlar
/// ve satırın altında işlem düğmeleri. Antrenörün, üyenin ve öğrenci
/// detayının randevu listelerinde ortak kullanılır.
class AppointmentTile extends StatelessWidget {
  const AppointmentTile({
    super.key,
    required this.appointment,
    required this.title,
    this.actions = const [],
    this.footnote,
  });

  final Appointment appointment;

  /// Karşı tarafın adı: antrenörün listesinde üye, üyenin listesinde antrenör.
  final String title;

  /// Yalnızca o anda yapılabilecek işlemlerin düğmeleri.
  final List<Widget> actions;

  /// Düğmelerin yerine geçen açıklama (ör. "İptal süresi doldu").
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final notes = [
      if (appointment.memberNote != null)
        'Üyenin notu: ${appointment.memberNote}',
      if (appointment.responseNote != null)
        'Antrenörün notu: ${appointment.responseNote}',
      if (appointment.cancelReason != null)
        'İptal nedeni: ${appointment.cancelReason}',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusChip(
                label: appointment.status.label,
                tone: appointmentStatusTone(appointment.status),
              ),
            ],
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            '${AppDateUtils.dayTime(appointment.startAt)}–'
            '${AppDateUtils.time(appointment.endAt)}',
          ),
          for (final note in notes) Text(note, style: muted),
          if (footnote != null)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Text(footnote!, style: muted),
            ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.sm),
              child: Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.xs,
                children: actions,
              ),
            ),
          const Divider(height: Spacing.lg),
        ],
      ),
    );
  }
}
