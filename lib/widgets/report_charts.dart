// P-13.5, P-13.6 – Çubuk ve çizgi grafik (yönetici ana sayfası ve rapor ekranı)
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/spacing.dart';
import '../core/utils/measurement_utils.dart';

/// Grafiğin bir çubuğu ya da noktası: eksen etiketi ve değer.
typedef ChartEntry = ({String label, double value});

/// Grafiklerin ortak ölçüleri ve eksen hesapları.
abstract final class _ChartLayout {
  /// Son çubuğun ya da noktanın kenara yapışmaması için bırakılan boşluk.
  static const double edge = Spacing.sm;

  /// Grafiğin sağında bırakılan boşluk. Tek satırlık etiket noktasının tam
  /// altında durur; son etiketin yarısı grafiğin dışına taşmasın diye yarım
  /// etiket genişliği kadar yer ayrılır.
  static double rightInset(double labelWidth, int labelLines) =>
      labelLines > 1 ? edge : labelWidth / 2;

  /// Dikey eksen aralığı; sayım grafiğinde en az 1.
  static double step(double top, {required bool wholeNumbers}) =>
      MeasurementUtils.axisStep(0, top, minStep: wholeNumbers ? 1 : 0);

  /// Dikey eksenin üst sınırı: en büyük değerin biraz üstü; hepsi sıfırsa 1.
  static double maxY(List<ChartEntry> entries) {
    final highest = entries.fold<double>(
      0,
      (current, entry) => math.max(current, entry.value),
    );
    return highest <= 0 ? 1 : highest * 1.15;
  }

  /// Yatay eksende etiketi yazılacak sıralar: ilk ve son her zaman; araya
  /// genişlik elverdiği kadar.
  static Set<int> labels(int count, double width, double labelWidth) =>
      MeasurementUtils.labelIndexes(count, width ~/ labelWidth);

  static FlGridData grid(ColorScheme colors, double step) => FlGridData(
    drawVerticalLine: false,
    horizontalInterval: step,
    getDrawingHorizontalLine: (_) =>
        FlLine(color: colors.outlineVariant, strokeWidth: 1),
  );

  static AxisTitles leftTitles({
    required double step,
    required double reserved,
    required TextStyle? style,
    required String Function(double value) format,
  }) {
    return AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        interval: step,
        reservedSize: reserved,
        // Üst sınırdaki değer ara çizgilerin yazısıyla üst üste binmesin.
        maxIncluded: false,
        getTitlesWidget: (value, meta) => SideTitleWidget(
          meta: meta,
          child: Text(format(value), style: style, maxLines: 1),
        ),
      ),
    );
  }

  static AxisTitles bottomTitles({
    required List<ChartEntry> entries,
    required Set<int> shown,
    required double slotWidth,
    required int maxLines,
    required TextStyle? style,
  }) {
    return AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        interval: 1,
        reservedSize: maxLines == 1 ? 28 : 44,
        getTitlesWidget: (value, meta) {
          final index = value.round();
          if (value != index.toDouble() ||
              index < 0 ||
              index >= entries.length ||
              !shown.contains(index)) {
            return const SizedBox.shrink();
          }
          final label = Text(
            entries[index].label,
            style: style,
            maxLines: maxLines,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          );
          // Etiket her zaman çubuğunun ya da noktasının tam altındadır. Çok
          // satırlı etiket kendi yerinin genişliğine sığdırılır.
          return SideTitleWidget(
            meta: meta,
            child: maxLines > 1
                ? SizedBox(width: slotWidth, child: label)
                : label,
          );
        },
      ),
    );
  }

  static double height(double width) => (width * 0.55).clamp(180.0, 280.0);
}

/// Çubuk grafik. Değerler sıfırdan başlar; dikey eksende yaklaşık dört
/// yuvarlak değer yazar. Çubuğa dokununca etiketi ve değeri görünür.
class SimpleBarChart extends StatelessWidget {
  const SimpleBarChart({
    super.key,
    required this.entries,
    required this.formatValue,
    required this.semanticLabel,
    this.axisWidth = 44,
    this.labelWidth = 72,
    this.labelLines = 1,
    this.wholeNumbers = false,
  });

  final List<ChartEntry> entries;

  /// Değerin yazılışı (eksen ve dokununca açılan bilgi): "12", "1.500,00 ₺".
  final String Function(double value) formatValue;

  /// Ekran okuyucuya okunan özet.
  final String semanticLabel;

  /// Dikey eksen yazılarına ayrılan genişlik.
  final double axisWidth;

  /// Bir yatay eksen etiketinin kapladığı yaklaşık genişlik.
  final double labelWidth;

  /// Yatay eksen etiketinin satır sayısı (uzun adlar için 2).
  final int labelLines;

  /// Değerler sayım mı (kişi, kayıt). true ise dikey eksende yalnızca tam
  /// sayılar yazar.
  final bool wholeNumbers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final top = _ChartLayout.maxY(entries);
    final step = _ChartLayout.step(top, wholeNumbers: wholeNumbers);
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = _ChartLayout.rightInset(labelWidth, labelLines);
        final plotWidth = constraints.maxWidth - axisWidth - inset;
        final shown = _ChartLayout.labels(
          entries.length,
          plotWidth,
          labelWidth,
        );
        final slot = plotWidth / math.max(1, entries.length);
        return Semantics(
          label: semanticLabel,
          child: SizedBox(
            height: _ChartLayout.height(constraints.maxWidth),
            child: Padding(
              padding: EdgeInsets.only(top: _ChartLayout.edge, right: inset),
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: top,
                  alignment: BarChartAlignment.spaceAround,
                  barGroups: [
                    for (var index = 0; index < entries.length; index++)
                      BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: entries[index].value,
                            color: colors.primary,
                            // Çubuk, kendine düşen yerin yarısını kaplar.
                            width: (slot * 0.5).clamp(3.0, 28.0),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      ),
                  ],
                  gridData: _ChartLayout.grid(colors, step),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: _ChartLayout.leftTitles(
                      step: step,
                      reserved: axisWidth,
                      style: style,
                      format: formatValue,
                    ),
                    bottomTitles: _ChartLayout.bottomTitles(
                      entries: entries,
                      shown: shown,
                      slotWidth: plotWidth / math.max(1, shown.length),
                      maxLines: labelLines,
                      style: style,
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => colors.inverseSurface,
                      getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                        '${entries[group.x].label}\n${formatValue(rod.toY)}',
                        TextStyle(color: colors.onInverseSurface),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Çizgi grafik. Değerler sıfırdan başlar; her kayıt bir noktadır. Noktaya
/// dokununca etiketi ve değeri görünür.
class SimpleLineChart extends StatelessWidget {
  const SimpleLineChart({
    super.key,
    required this.entries,
    required this.formatValue,
    required this.semanticLabel,
    this.axisWidth = 44,
    this.labelWidth = 72,
    this.wholeNumbers = false,
  });

  final List<ChartEntry> entries;
  final String Function(double value) formatValue;
  final String semanticLabel;
  final double axisWidth;
  final double labelWidth;

  /// Değerler sayım mı; true ise dikey eksende yalnızca tam sayılar yazar.
  final bool wholeNumbers;

  /// Çizgi grafiğin etiketleri tek satırdır.
  static const int labelLines = 1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final top = _ChartLayout.maxY(entries);
    final step = _ChartLayout.step(top, wholeNumbers: wholeNumbers);
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = _ChartLayout.rightInset(labelWidth, labelLines);
        final plotWidth = constraints.maxWidth - axisWidth - inset;
        final shown = _ChartLayout.labels(
          entries.length,
          plotWidth,
          labelWidth,
        );
        return Semantics(
          label: semanticLabel,
          child: SizedBox(
            height: _ChartLayout.height(constraints.maxWidth),
            child: Padding(
              padding: EdgeInsets.only(top: _ChartLayout.edge, right: inset),
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: math.max(1, entries.length - 1).toDouble(),
                  minY: 0,
                  maxY: top,
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var index = 0; index < entries.length; index++)
                          FlSpot(index.toDouble(), entries[index].value),
                      ],
                      color: colors.primary,
                      barWidth: 3,
                      // Çok noktalı seride noktalar çizgiyi kalabalıklaştırır.
                      dotData: FlDotData(show: entries.length <= 31),
                    ),
                  ],
                  gridData: _ChartLayout.grid(colors, step),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: _ChartLayout.leftTitles(
                      step: step,
                      reserved: axisWidth,
                      style: style,
                      format: formatValue,
                    ),
                    bottomTitles: _ChartLayout.bottomTitles(
                      entries: entries,
                      shown: shown,
                      slotWidth: labelWidth,
                      maxLines: 1,
                      style: style,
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
                            '${entries[spot.x.round()].label}\n'
                            '${formatValue(spot.y)}',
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
    );
  }
}
