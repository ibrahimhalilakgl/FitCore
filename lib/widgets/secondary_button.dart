// P-1.5 – İkincil işlem düğmesi
import 'package:material_ui/material_ui.dart';

import '../core/theme/spacing.dart';

/// Ana işlemin yanındaki ikincil işlem için çerçeveli düğme. [isLoading]
/// true iken ilerleme göstergesi gösterir ve tıklanamaz.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  /// true ise bulunduğu alanın tüm genişliğini kaplar.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (isLoading) {
      child = const SizedBox.square(
        dimension: Spacing.xl,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (icon == null) {
      child = Text(label, textAlign: TextAlign.center);
    } else {
      child = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: Spacing.lg + Spacing.xs),
          const SizedBox(width: Spacing.sm),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      );
    }
    final button = OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      child: child,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
