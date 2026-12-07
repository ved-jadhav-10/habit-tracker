import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/app_icons.dart';
import '../../habits/domain/habit_logic.dart';

/// Habits down the side, the seven days of the week across. A filled square means done.
class WeekHabitGrid extends StatelessWidget {
  const WeekHabitGrid({
    super.key,
    required this.habits,
    required this.values,
    required this.weekStart,
    required this.today,
  });

  final List<Habit> habits;
  final Map<String, Map<String, double>> values;
  final DateTime weekStart;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = [for (var i = 0; i < 7; i++) DateTime(weekStart.year, weekStart.month, weekStart.day + i)];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        ExcludeSemantics(
          child: Row(children: [
            const Expanded(child: SizedBox()),
            for (final d in days)
              SizedBox(
                width: 32,
                child: Center(
                  child: Text(DateFormat('E').format(d).substring(0, 1),
                      style: AppText.small.copyWith(
                        color: isSameDay(d, today) ? c.text : c.muted,
                        fontWeight: isSameDay(d, today) ? FontWeight.w700 : FontWeight.w400,
                      )),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 4),
        for (final h in habits)
          Semantics(
            label: _summary(h, days),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Icon(iconFor(h.icon), size: 16, color: c.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(h.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(color: c.text)),
                ),
                for (final d in days) _cell(c, h, d),
              ]),
            ),
          ),
      ]),
    );
  }

  bool _done(Habit h, DateTime d) =>
      !d.isAfter(today) && isScheduled(h, d) && isDayOk(h, values[h.id]?[dayKey(d)] ?? 0);

  /// What the squares of one row say, for screen readers.
  String _summary(Habit h, List<DateTime> days) {
    final names = [for (final d in days) if (_done(h, d)) DateFormat('EEEE').format(d)];
    return '${h.name}, ${names.isEmpty ? 'not done this week' : 'done on ${names.join(', ')}'}';
  }

  Widget _cell(AppColors c, Habit h, DateTime d) {
    final future = d.isAfter(today);
    final scheduled = isScheduled(h, d) && !future;
    final done = _done(h, d);
    return SizedBox(
      width: 32,
      child: Center(
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: done ? c.text : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: !scheduled ? Colors.transparent : (done ? c.text : c.border)),
          ),
        ),
      ),
    );
  }
}

/// A month as a calendar, each day shaded by its habit score.
class MonthHeatCalendar extends StatelessWidget {
  const MonthHeatCalendar({super.key, required this.month, required this.scores, required this.today});

  final DateTime month;
  final Map<String, double> scores;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final first = DateTime(month.year, month.month, 1);
    final last = endOfMonth(first);
    final lead = first.weekday - DateTime.monday;
    final cells = lead + last.day;
    final rows = (cells / 7).ceil();
    final green = c.tag(TagColor.green).foreground;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        Row(children: [
          for (final l in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
            Expanded(child: Center(child: Text(l, style: AppText.small.copyWith(color: c.muted)))),
        ]),
        const SizedBox(height: 4),
        for (var r = 0; r < rows; r++)
          Row(children: [
            for (var col = 0; col < 7; col++)
              Expanded(child: _day(c, green, r * 7 + col - lead + 1, last.day)),
          ]),
      ]),
    );
  }

  Widget _day(AppColors c, Color green, int dayNumber, int daysInMonth) {
    if (dayNumber < 1 || dayNumber > daysInMonth) return const SizedBox(height: 40);
    final date = DateTime(month.year, month.month, dayNumber);
    final score = scores[dayKey(date)];
    final isToday = isSameDay(date, today);
    final shade = score == null ? null : green.withValues(alpha: 0.15 + 0.7 * score);
    return Semantics(
      label: '${DateFormat('d MMMM').format(date)}${score == null ? '' : ', ${(score * 100).round()} percent'}',
      excludeSemantics: true,
      child: Container(
        height: 36,
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: shade ?? c.surface,
          borderRadius: BorderRadius.circular(6),
          border: isToday ? Border.all(color: c.text) : null,
        ),
        child: Text('$dayNumber',
            style: AppText.small.copyWith(color: date.isAfter(today) ? c.muted : c.text)),
      ),
    );
  }
}
