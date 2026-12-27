// P-1.5 – Bilgi ve uyarı bandı
import 'package:material_ui/material_ui.dart';

import '../core/theme/spacing.dart';
import '../core/theme/theme_colors.dart';

/// Ekranın üstünde gösterilen bilgi ya da uyarı bandı ("Üyeliğinizin
/// bitmesine 3 gün kaldı"). Rengi durum anlamından gelir.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.tone = StatusTone.info,
    this.icon = Icons.info_outline,
    this.action,
  });

  final String message;
  final StatusTone tone;
  final IconData icon;

  /// Bandın sağında gösterilecek isteğe bağlı düğme.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = ThemeColors.status(tone, theme.brightness);
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(Spacing.radius),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.foreground),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.foreground,
              ),
            ),
          ),
          if (action != null) ...[const SizedBox(width: Spacing.sm), action!],
        ],
      ),
    );
  }
}
