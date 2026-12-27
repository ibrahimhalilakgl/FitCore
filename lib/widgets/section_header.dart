// P-1.5 – Bölüm başlığı
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/spacing.dart';

/// Bölüm başlığı ve isteğe bağlı "Tümünü gör" bağlantısı.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.onSeeAll});

  final String title;

  /// Verilmezse bağlantı gösterilmez.
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (onSeeAll != null) ...[
          const SizedBox(width: Spacing.sm),
          TextButton(onPressed: onSeeAll, child: const Text(AppStrings.seeAll)),
        ],
      ],
    );
  }
}
