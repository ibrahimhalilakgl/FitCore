// P-11.2 – Ortak ölçüm görünümü: özet, grafik ve geçmiş (S21 ve S26)
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/permissions.dart';
import '../core/theme/spacing.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/measurement_utils.dart';
import '../models/body_measurement.dart';
import '../providers/measurement/measurement_providers.dart';
import '../providers/user/user_providers.dart';
import 'app_feedback.dart';
import 'async_value_view.dart';
import 'confirm_dialog.dart';
import 'empty_state.dart';
import 'filter_chips_bar.dart';
import 'info_banner.dart';
import 'measurement_form_sheet.dart';
import 'secondary_button.dart';
import 'section_header.dart';

/// [memberId] üyesinin ölçümleri: son ölçümün özeti, gelişim grafiği ve
/// geçmiş. Üyenin kendi ekranında (S21) ve antrenörün öğrenci detayında (S26)
/// aynı bileşen kullanılır.
class MeasurementView extends ConsumerWidget {
  const MeasurementView({super.key, required this.memberId});

  final String memberId;

  static const String addLabel = 'Ölçüm ekle';

  void _openForm(BuildContext context, [BodyMeasurement? measurement]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          MeasurementFormSheet(memberId: memberId, measurement: measurement),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    BodyMeasurement measurement,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Ölçümü sil',
      message:
          '${AppDateUtils.date(measurement.measuredAt)} tarihli ölçüm kalıcı '
          'olarak silinecek.',
      confirmLabel: 'Sil',
      isDestructive: true,
    );
    if (!confirmed) return;
    final ok = await ref
        .read(measurementControllerProvider.notifier)
        .delete(measurement.id);
    if (!context.mounted) return;
    if (ok) {
      showAppMessage(context, 'Ölçüm silindi.');
    } else {
      showAppFailure(context, ref.read(measurementControllerProvider).error!);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(
      currentUserProvider.select((user) => user.value?.id),
    );
    final isOwn = userId == memberId;
    // Üye kendi ölçümünü, antrenör öğrencisinin ölçümünü ayrı yetki koduyla
    // yönetir (docs/06, Bölüm 4.3).
    final canManage = ref
        .watch(permissionsProvider)
        .contains(
          isOwn
              ? Permissions.measurementManageOwn
              : Permissions.measurementManageClients,
        );
    return AsyncValueView<List<BodyMeasurement>>(
      value: ref.watch(measurementsProvider(memberId)),
      onRetry: () => ref.invalidate(measurementsProvider(memberId)),
      isEmpty: (items) => items.isEmpty,
      empty: EmptyState(
        icon: Icons.monitor_weight_outlined,
        title: 'Henüz ölçüm yok',
        description: isOwn
            ? 'İlk ölçümünüzü ekleyerek gelişiminizi takip etmeye başlayın.'
            : 'Öğrencinizin ilk ölçümünü ekleyerek gelişimini takip etmeye '
                  'başlayın.',
        actionLabel: canManage ? addLabel : null,
        onAction: canManage ? () => _openForm(context) : null,
      ),
      builder: (items) => ListView(
        padding: const EdgeInsets.all(Spacing.screen),
        children: [
          if (canManage) ...[
            SecondaryButton(
              label: addLabel,
              icon: Icons.add,
              onPressed: () => _openForm(context),
            ),
            const SizedBox(height: Spacing.lg),
          ],
          // Ölçümler yeniden eskiye gelir; ilki son ölçümdür.
          MeasurementSummaryCard(measurement: items.first),
          const SizedBox(height: Spacing.lg),
          MeasurementChartSection(measurements: items),
          const SizedBox(height: Spacing.lg),
          const SectionHeader(title: 'Geçmiş'),
          for (final measurement in items)
            MeasurementTile(
              measurement: measurement,
              recorder: MeasurementUtils.recorderLabel(measurement, userId),
              // BR-MSR-03: düzenleme ve silme yalnızca kaydı girene görünür.
              canModify:
                  canManage && MeasurementUtils.canModify(measurement, userId),
              onEdit: () => _openForm(context, measurement),
              onDelete: () => _delete(context, ref, measurement),
            ),
        ],
      ),
    );
  }
}

/// Özet kartı: son ölçümün tarihi ve girilmiş değerleri.
class MeasurementSummaryCard extends StatelessWidget {
  const MeasurementSummaryCard({super.key, required this.measurement});

  final BodyMeasurement measurement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Son ölçüm', style: theme.textTheme.titleMedium),
            Text(AppDateUtils.date(measurement.measuredAt), style: muted),
            const SizedBox(height: Spacing.md),
            Wrap(
              spacing: Spacing.xl,
              runSpacing: Spacing.md,
              children: [
                for (final value in MeasurementUtils.valuesOf(measurement))
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(value.metric.label, style: muted),
                      Text(value.text, style: theme.textTheme.titleMedium),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Grafik bölümü: ölçüm türü seçici ve seçilen türün çizgi grafiği.
class MeasurementChartSection extends StatefulWidget {
  const MeasurementChartSection({super.key, required this.measurements});

  final List<BodyMeasurement> measurements;

  static const String tooFewMessage = 'Grafik için en az iki ölçüm gerekir.';

  @override
  State<MeasurementChartSection> createState() =>
      _MeasurementChartSectionState();
}

class _MeasurementChartSectionState extends State<MeasurementChartSection> {
  MeasurementMetric _metric = MeasurementMetric.weight;

  @override
  Widget build(BuildContext context) {
    final points = MeasurementUtils.chartPoints(widget.measurements, _metric);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Grafik'),
        FilterChipsBar<MeasurementMetric>(
          options: {
            for (final metric in MeasurementMetric.values) metric: metric.label,
          },
          selected: _metric,
          onSelected: (metric) => setState(() => _metric = metric),
        ),
        const SizedBox(height: Spacing.md),
        // Seçilen türün değeri ikiden az ölçümde varsa çizgi çizilemez.
        if (points.length < 2)
          const InfoBanner(message: MeasurementChartSection.tooFewMessage)
        else
          MeasurementChart(points: points, metric: _metric),
      ],
    );
  }
}

/// Seçilen ölçüm türünün zaman içindeki değişimi. Her ölçüm bir noktadır;
/// noktalar eskiden yeniye eşit aralıklarla dizilir (BR-MSR-06).
class MeasurementChart extends StatelessWidget {
  const MeasurementChart({
    super.key,
    required this.points,
    required this.metric,
  });

  /// Eskiden yeniye noktalar; en az iki tane.
  final List<ChartPoint> points;
  final MeasurementMetric metric;

  /// Dikey eksen yazılarına ayrılan genişlik.
  static const double _axisWidth = 44;

  /// Son noktanın grafiğin kenarına yapışmaması için sağda bırakılan boşluk.
  static const double _edge = Spacing.sm;

  /// Bir tarih etiketinin ("09.12.2026") kapladığı yaklaşık genişlik.
  static const double _labelWidth = 88;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final values = [for (final point in points) point.value];
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    // Çizgi kutunun kenarına yapışmasın; değerler eşitse de aralık oluşsun.
    final margin = math.max((high - low) * 0.15, 1.0);
    // Dikey eksende yuvarlak değerler ve ekran yüksekliğinden bağımsız,
    // yaklaşık dört çizgi.
    final step = MeasurementUtils.axisStep(low - margin, high + margin);
    final first = metric.format(points.first.value);
    final last = metric.format(points.last.value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${metric.label} (${metric.unit})', style: labelStyle),
        const SizedBox(height: Spacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final labels = MeasurementUtils.labelIndexes(
              points.length,
              (width - _axisWidth - _edge) ~/ _labelWidth,
            );
            return Semantics(
              label:
                  '${metric.label} grafiği: ${points.length} ölçüm, ilk $first, '
                  'son $last',
              child: SizedBox(
                // Dar ekranda kısa, geniş ekranda sınırlı yükseklik.
                height: (width * 0.55).clamp(180.0, 280.0),
                child: Padding(
                  padding: const EdgeInsets.only(top: _edge, right: _edge),
                  child: LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: (points.length - 1).toDouble(),
                      minY: low - margin,
                      maxY: high + margin,
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            for (var index = 0; index < points.length; index++)
                              FlSpot(index.toDouble(), points[index].value),
                          ],
                          color: colors.primary,
                          barWidth: 3,
                        ),
                      ],
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: step,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: colors.outlineVariant,
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: step,
                            reservedSize: _axisWidth,
                            // Uçtaki değerler ara çizgilerin yazısıyla üst üste
                            // binmesin.
                            minIncluded: false,
                            maxIncluded: false,
                            getTitlesWidget: (value, meta) => SideTitleWidget(
                              meta: meta,
                              child: Text(
                                MeasurementUtils.formatNumber(
                                  double.parse(value.toStringAsFixed(1)),
                                ),
                                style: labelStyle,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final index = value.round();
                              if (value != index.toDouble() ||
                                  !labels.contains(index)) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                // İlk ve son tarih grafiğin dışına taşmaz.
                                fitInside: SideTitleFitInsideData.fromTitleMeta(
                                  meta,
                                  distanceFromEdge: 0,
                                ),
                                child: Text(
                                  AppDateUtils.shortDate(points[index].date),
                                  style: labelStyle,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          fitInsideHorizontally: true,
                          fitInsideVertically: true,
                          getTooltipColor: (_) => colors.inverseSurface,
                          getTooltipItems: (spots) => [
                            for (final spot in spots)
                              LineTooltipItem(
                                '${AppDateUtils.shortDate(points[spot.x.round()].date)}\n'
                                '${metric.format(spot.y)}',
                                TextStyle(color: colors.onInverseSurface),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Geçmiş satırı: tarih, kilo, girilen diğer değerler ve kaydı kimin girdiği.
class MeasurementTile extends StatelessWidget {
  const MeasurementTile({
    super.key,
    required this.measurement,
    required this.recorder,
    required this.canModify,
    required this.onEdit,
    required this.onDelete,
  });

  final BodyMeasurement measurement;

  /// "Siz", "Antrenörünüz", "Üye" ya da "Antrenör".
  final String recorder;
  final bool canModify;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final note = measurement.note;
    // Kilo yalın yazılır; diğer değerler adıyla birlikte.
    final values = [
      for (final value in MeasurementUtils.valuesOf(measurement))
        value.metric == MeasurementMetric.weight
            ? value.text
            : '${value.metric.label} ${value.text}',
    ].join(' • ');
    return Card(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.lg,
          Spacing.sm,
          Spacing.sm,
          Spacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppDateUtils.date(measurement.measuredAt),
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (canModify) ...[
                  IconButton(
                    tooltip: 'Düzenle',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Sil',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ] else
                  // Düğme yokken de satır yüksekliği aynı kalsın.
                  const SizedBox(height: 48),
              ],
            ),
            Text(values),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: Spacing.xs),
                child: Text('Not: $note', style: muted),
              ),
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Text('Kaydeden: $recorder', style: muted),
            ),
          ],
        ),
      ),
    );
  }
}
