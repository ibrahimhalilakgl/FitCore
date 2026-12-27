// P-1.5 – Yatay kaydırılan süzgeç etiketleri
import 'package:material_ui/material_ui.dart';

import '../core/theme/spacing.dart';

/// Listelerin üstündeki süzgeç satırı. Seçenekler sığmazsa yatay kaydırılır.
/// [options], değer → görünen metin eşlemesidir; aynı anda biri seçilidir.
class FilterChipsBar<T> extends StatelessWidget {
  const FilterChipsBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final entry in options.entries)
            Padding(
              padding: const EdgeInsets.only(right: Spacing.sm),
              child: ChoiceChip(
                label: Text(entry.value),
                selected: entry.key == selected,
                onSelected: (_) => onSelected(entry.key),
              ),
            ),
        ],
      ),
    );
  }
}
