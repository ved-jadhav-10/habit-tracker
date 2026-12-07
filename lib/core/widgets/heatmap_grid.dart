import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../utils/dates.dart';

/// GitHub-style grid: one column per week (Monday to Sunday, top to bottom),
/// ending with the week that contains [end]. Each day is shaded by its
/// intensity, from 0 (empty) to 1 (full).
class HeatmapGrid extends StatelessWidget {
  const HeatmapGrid({
    super.key,
    required this.intensity,
    required this.end,
    required this.color,
    this.weeks = 20,
    this.gap = 3,
  });

  /// Intensity per day key (yyyy-MM-dd). Missing days count as 0.
  final Map<String, double> intensity;
  final DateTime end;
  final Color color;
  final int weeks;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lastDay = dateOnly(end);
    final firstMonday = startOfWeek(lastDay).subtract(Duration(days: 7 * (weeks - 1)));

    final from = dayKey(firstMonday);
    final to = dayKey(lastDay);
    final active = intensity.entries
        .where((e) => e.value > 0 && e.key.compareTo(from) >= 0 && e.key.compareTo(to) <= 0)
        .length;

    return LayoutBuilder(builder: (context, box) {
      final cell = ((box.maxWidth - gap * (weeks - 1)) / weeks).clamp(6.0, 28.0);
      return Semantics(
        excludeSemantics: true,
        label: 'Activity for the last $weeks weeks, $active active ${active == 1 ? 'day' : 'days'}',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var w = 0; w < weeks; w++) ...[
              if (w > 0) SizedBox(width: gap),
              Column(
                children: [
                  for (var d = 0; d < 7; d++) ...[
                    if (d > 0) SizedBox(height: gap),
                    _cell(
                      DateTime(firstMonday.year, firstMonday.month, firstMonday.day + w * 7 + d),
                      lastDay,
                      cell,
                      c,
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _cell(DateTime day, DateTime lastDay, double size, AppColors c) {
    if (day.isAfter(lastDay)) return SizedBox(width: size, height: size);
    final v = (intensity[dayKey(day)] ?? 0).clamp(0.0, 1.0);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: v == 0 ? c.hover : Color.lerp(c.hover, color, 0.35 + 0.65 * v),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
