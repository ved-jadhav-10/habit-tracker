import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../domain/body_logic.dart';

/// Minimal line chart of weight over time. Needs two or more weigh-ins.
class WeightChart extends StatelessWidget {
  const WeightChart({super.key, required this.logs});

  /// Any order; entries without a weight are skipped.
  final List<BodyLog> logs;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final w = weighIns(logs);
    if (w.length < 2) return const SizedBox.shrink();

    final first = parseDay(w.first.day);
    final spots = [
      for (final l in w) FlSpot((daysBetween(first, parseDay(l.day)).length - 1).toDouble(), l.weight!),
    ];
    final values = w.map((l) => l.weight!);
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final pad = (max - min) < 1 ? 1.0 : (max - min) * 0.15;

    return Semantics(
      label: 'Weight chart, ${w.length} weigh-ins, from ${formatNumber(w.first.weight!)} kg to '
          '${formatNumber(w.last.weight!)} kg, lowest ${formatNumber(min)}, highest ${formatNumber(max)}',
      excludeSemantics: true,
      child: SizedBox(
        height: 140,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 28, 0),
          child: LineChart(
            LineChartData(
              minY: min - pad,
              maxY: max + pad,
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                bottomTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    maxIncluded: false,
                    minIncluded: false,
                    getTitlesWidget: (v, _) => Text(formatNumber(v),
                        style: AppText.small.copyWith(color: c.muted, fontSize: 10)),
                  ),
                ),
              ),
              lineTouchData: const LineTouchData(enabled: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  color: c.text,
                  barWidth: 2,
                  isCurved: false,
                  dotData: FlDotData(
                    getDotPainter: (a, b, c2, d) =>
                        FlDotCirclePainter(radius: 3, color: c.text, strokeWidth: 0),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
