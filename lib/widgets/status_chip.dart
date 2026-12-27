// P-1.5 – Renkli durum etiketi
import 'package:material_ui/material_ui.dart';

import '../core/theme/spacing.dart';
import '../core/theme/theme_colors.dart';

/// Üyelik, randevu ve başvuru durumlarını gösteren etiket. Durum yalnızca
/// renkle verilmez; her zaman metin de içerir (docs/05, Bölüm 2.2).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = ThemeColors.status(tone, theme.brightness);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.sm,
        vertical: Spacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(Spacing.sm),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelMedium?.copyWith(
          color: colors.foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
