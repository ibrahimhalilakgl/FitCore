// P-1.5 – Ana işlem düğmesi
import 'package:material_ui/material_ui.dart';

import '../core/theme/spacing.dart';

/// Ekranın ana işlemini başlatan dolu düğme. [isLoading] true iken ilerleme
/// göstergesi gösterir ve tıklanamaz; böylece işlem iki kez gönderilmez.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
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
    final button = FilledButton(
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? const SizedBox.square(
              dimension: Spacing.xl,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : _ButtonContent(label: label, icon: icon),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (icon == null) return Text(label, textAlign: TextAlign.center);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: Spacing.lg + Spacing.xs),
        const SizedBox(width: Spacing.sm),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
  }
}
