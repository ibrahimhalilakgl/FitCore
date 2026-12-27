// P-1.5 – Etiketli, doğrulamalı açılır liste
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';

/// Formlardaki açılır liste. [items], değer → görünen metin eşlemesidir.
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.validator,
    this.isOptional = false,
    this.enabled = true,
  });

  final String label;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;
  final T? value;
  final String? Function(T?)? validator;
  final bool isOptional;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      // Alan yalnızca ilk değerini okur; dışarıdan değer değiştiğinde yeniden
      // kurulması için anahtar değere bağlanır.
      key: ValueKey<T?>(value),
      initialValue: value,
      isExpanded: true,
      validator: validator,
      onChanged: enabled ? onChanged : null,
      decoration: InputDecoration(
        labelText: isOptional ? '$label ${AppStrings.optionalSuffix}' : label,
      ),
      items: [
        for (final entry in items.entries)
          DropdownMenuItem<T>(
            value: entry.key,
            child: Text(entry.value, overflow: TextOverflow.ellipsis),
          ),
      ],
    );
  }
}
