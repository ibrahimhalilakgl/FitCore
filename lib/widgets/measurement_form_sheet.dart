// P-11.2 – Ölçüm formu (alt sayfa)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/errors/failure_mapper.dart';
import '../core/theme/spacing.dart';
import '../core/utils/measurement_utils.dart';
import '../core/utils/validators.dart';
import '../models/body_measurement.dart';
import '../models/enums.dart';
import '../providers/measurement/measurement_providers.dart';
import 'app_date_field.dart';
import 'app_feedback.dart';
import 'app_text_field.dart';
import 'primary_button.dart';

/// Ölçüm ekleme ve düzenleme formu. Ölçüm [memberId] için kaydedilir; kaydı
/// giren oturumdaki kullanıcıdır (üyenin kendisi ya da antrenörü).
class MeasurementFormSheet extends ConsumerStatefulWidget {
  const MeasurementFormSheet({
    super.key,
    required this.memberId,
    this.measurement,
  });

  final String memberId;

  /// Düzenlenen ölçüm; yeni ölçümde null.
  final BodyMeasurement? measurement;

  @override
  ConsumerState<MeasurementFormSheet> createState() =>
      _MeasurementFormSheetState();
}

class _MeasurementFormSheetState extends ConsumerState<MeasurementFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  /// Her ölçüm türünün metin alanı. Düzenlemede girilmiş değerlerle dolar.
  late final Map<MeasurementMetric, TextEditingController> _values = {
    for (final metric in MeasurementMetric.values)
      metric: TextEditingController(text: _initialText(metric)),
  };
  late final TextEditingController _note = TextEditingController(
    text: widget.measurement?.note ?? '',
  );
  late DateTime? _date = widget.measurement?.measuredAt ?? DateTime.now();
  bool _submitted = false;
  String? _error;

  String _initialText(MeasurementMetric metric) {
    final measurement = widget.measurement;
    final value = measurement == null ? null : metric.valueOf(measurement);
    return value == null ? '' : MeasurementUtils.formatNumber(value);
  }

  @override
  void dispose() {
    for (final controller in _values.values) {
      controller.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  /// Alandaki sayı; boşsa null. Virgül ve nokta ondalık ayırıcıdır.
  double? _read(MeasurementMetric metric) {
    final text = _values[metric]!.text.trim();
    return text.isEmpty ? null : Validators.parseDecimal(text);
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.measurement;
    final measurement = BodyMeasurement(
      id: existing?.id ?? '',
      memberId: widget.memberId,
      // Seçilen güne giriliş saati eklenir; düzenlemede ilk saat korunur.
      measuredAt: MeasurementUtils.withTimeOf(
        _date!,
        existing?.measuredAt ?? DateTime.now(),
      ),
      weightKg: _read(MeasurementMetric.weight)!,
      bodyFatPercent: _read(MeasurementMetric.bodyFat),
      muscleMassKg: _read(MeasurementMetric.muscleMass),
      chestCm: _read(MeasurementMetric.chest),
      waistCm: _read(MeasurementMetric.waist),
      hipCm: _read(MeasurementMetric.hip),
      armCm: _read(MeasurementMetric.arm),
      thighCm: _read(MeasurementMetric.thigh),
      note: _note.text,
      // Kaydı giren, eklemede denetleyicide belirlenir; düzenlemede değişmez.
      recordedBy: existing?.recordedBy ?? '',
      recordedByRole: existing?.recordedByRole ?? UserRole.member,
    );
    final controller = ref.read(measurementControllerProvider.notifier);
    final ok = existing == null
        ? await controller.add(
            memberId: widget.memberId,
            measurement: measurement,
          )
        : await controller.saveChanges(measurement);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      showAppMessage(context, 'Ölçüm kaydedildi.');
    } else {
      final error = ref.read(measurementControllerProvider).error;
      setState(() => _error = mapFailure(error ?? '').message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaving = ref.watch(measurementControllerProvider).isLoading;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.measurement == null ? 'Ölçüm ekle' : 'Ölçümü düzenle',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: Spacing.lg),
              AppDateField(
                label: 'Ölçüm tarihi',
                value: _date,
                firstDate: DateTime(today.year - 10, today.month, today.day),
                // BR-MSR-01: seçicide bugünden sonrası seçilemez; doğrulayıcı
                // ayrıca denetler.
                lastDate: today,
                validator: (value) =>
                    MeasurementValidators.date(value, DateTime.now()),
                onChanged: (value) => setState(() => _date = value),
                enabled: !isSaving,
              ),
              for (final metric in MeasurementMetric.values) ...[
                const SizedBox(height: Spacing.lg),
                AppTextField(
                  label: '${metric.label} (${metric.unit})',
                  controller: _values[metric],
                  validator: MeasurementValidators.forMetric(metric),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  // BR-MSR-02: yalnızca kilo zorunludur.
                  isOptional: metric != MeasurementMetric.weight,
                  enabled: !isSaving,
                ),
              ],
              const SizedBox(height: Spacing.lg),
              AppTextField(
                label: 'Not',
                controller: _note,
                validator: MeasurementValidators.note,
                maxLines: 2,
                isOptional: true,
                enabled: !isSaving,
              ),
              if (_error != null) ...[
                const SizedBox(height: Spacing.md),
                Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: Spacing.lg),
              PrimaryButton(
                label: AppStrings.save,
                isLoading: isSaving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
