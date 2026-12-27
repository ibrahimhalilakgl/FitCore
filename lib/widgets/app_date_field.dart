// P-1.5 – Etiketli, doğrulamalı tarih alanı
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/date_utils.dart';

/// Formlardaki tarih alanı. Tarih elle yazılmaz; dokunulduğunda açılan
/// seçiciyle seçilir (docs/05, Bölüm 6).
class AppDateField extends StatelessWidget {
  const AppDateField({
    super.key,
    required this.label,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.value,
    this.validator,
    this.isOptional = false,
    this.enabled = true,
  });

  final String label;
  final ValueChanged<DateTime> onChanged;

  /// Seçilebilecek en erken ve en geç gün.
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime? value;
  final String? Function(DateTime?)? validator;
  final bool isOptional;
  final bool enabled;

  Future<void> _pick(
    BuildContext context,
    FormFieldState<DateTime> field,
  ) async {
    final initial = field.value ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      // Başlangıç günü seçilebilir aralığın içinde olmak zorundadır.
      initialDate: initial.isBefore(firstDate)
          ? firstDate
          : (initial.isAfter(lastDate) ? lastDate : initial),
    );
    if (picked == null) return;
    field.didChange(picked);
    onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      // Dışarıdan değer değiştiğinde alanın yeniden kurulması için.
      key: ValueKey<DateTime?>(value),
      initialValue: value,
      validator: validator,
      builder: (field) {
        final selected = field.value;
        return InkWell(
          onTap: enabled ? () => _pick(context, field) : null,
          child: InputDecorator(
            isEmpty: selected == null,
            decoration: InputDecoration(
              labelText: isOptional
                  ? '$label ${AppStrings.optionalSuffix}'
                  : label,
              errorText: field.errorText,
              suffixIcon: const Icon(Icons.calendar_today_outlined),
            ),
            child: selected == null ? null : Text(AppDateUtils.date(selected)),
          ),
        );
      },
    );
  }
}
