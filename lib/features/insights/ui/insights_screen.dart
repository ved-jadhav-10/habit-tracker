import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/callout.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../body/domain/body_logic.dart';
import '../../food/domain/nutrition.dart';
import '../../habits/providers.dart';
import '../../sleep/domain/sleep_logic.dart';
import '../domain/insights_logic.dart';
import '../providers.dart';
import 'period_views.dart';
import 'weekly_review_card.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  bool _month = false;
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final key = (month: _month, offset: _offset);
    final range = periodRange(today, month: _month, offset: _offset);
    final insights = ref.watch(insightsProvider(key));
    final habits = ref.watch(activeHabitsProvider).value ?? const <Habit>[];
    final gridValues = ref.watch(habitGridValuesProvider(key));
    final correlations = ref.watch(correlationsProvider);

    final label = _month
        ? DateFormat('MMMM yyyy').format(range.from)
        : '${DateFormat('d MMM').format(range.from)} - ${DateFormat('d MMM').format(range.to)}';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const PageHeader(title: 'Insights', icon: LucideIcons.chartNoAxesColumn, subtitle: 'How things are going'),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
            child: Row(children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ChoiceChips<bool>(
                options: const [false, true],
                selected: {_month},
                labelOf: (m) => m ? 'Month' : 'Week',
                onTap: (m) => setState(() {
                  _month = m;
                  _offset = 0;
                }),
                  ),
                ),
              ),
              IconButton(
                tooltip: _month ? 'Previous month' : 'Previous week',
                icon: Icon(LucideIcons.chevronLeft, size: 18, color: c.muted),
                onPressed: () => setState(() => _offset--),
              ),
              IconButton(
                tooltip: _month ? 'Next month' : 'Next week',
                icon: Icon(LucideIcons.chevronRight, size: 18, color: _offset >= 0 ? c.border : c.muted),
                onPressed: _offset >= 0 ? null : () => setState(() => _offset++),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(label, style: AppText.h3.copyWith(color: c.text)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Expanded(
                child: StatTile(
                  value: insights.habitScheduled == 0 ? '-' : '${(insights.habitRate * 100).round()}%',
                  label: 'Habits done',
                ),
              ),
              Expanded(child: StatTile(value: '${insights.tasksDone}', label: 'Tasks done')),
              Expanded(child: StatTile(value: '${insights.workouts}', label: 'Workouts')),
            ]),
          ),
          const SizedBox(height: 20),
          _heading(context, 'Habits'),
          if (habits.isEmpty)
            const EmptyState(icon: LucideIcons.circleCheck, message: 'Add habits to see how you do.')
          else if (_month)
            MonthHeatCalendar(month: range.from, scores: insights.dayScores, today: today)
          else
            WeekHabitGrid(habits: habits, values: gridValues, weekStart: range.from, today: today),
          if (insights.topStreaks.isNotEmpty) ...[
            const SizedBox(height: 16),
            _heading(context, 'Best current streaks'),
            for (final s in insights.topStreaks)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Row(children: [
                  Icon(iconFor(s.habit.icon), size: 16, color: c.muted),
                  const SizedBox(width: 8),
                  Expanded(child: Text(s.habit.name, style: AppText.body.copyWith(color: c.text))),
                  Text('${s.streak.current} ${s.streak.inWeeks ? 'wk' : 'd'}',
                      style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
                ]),
              ),
          ],
          if (insights.sleep.nights > 0) ...[
            const SizedBox(height: 16),
            _heading(context, 'Sleep'),
            _row(context, [
              StatTile(value: formatHours(insights.sleep.averageHours), label: 'Average'),
              StatTile(value: '±${insights.sleep.consistencyMinutes.round()}m', label: 'Bedtime spread'),
              StatTile(value: '${insights.sleep.nights}', label: 'Nights'),
            ]),
          ],
          if (insights.mood.entries > 0) ...[
            const SizedBox(height: 16),
            _heading(context, 'Mood'),
            _row(context, [
              StatTile(
                value: insights.mood.averageMood == 0 ? '-' : insights.mood.averageMood.toStringAsFixed(1),
                label: 'Average mood',
              ),
              StatTile(
                value: insights.mood.averageEnergy == 0 ? '-' : insights.mood.averageEnergy.toStringAsFixed(1),
                label: 'Average energy',
              ),
              StatTile(
                value: insights.mood.topTags.isEmpty ? '-' : insights.mood.topTags.first,
                label: 'Top tag',
              ),
            ]),
          ],
          if (insights.avgKcal != null || insights.weightChange != null) ...[
            const SizedBox(height: 16),
            _heading(context, 'Body and food'),
            _row(context, [
              StatTile(
                value: insights.avgKcal == null ? '-' : whole(insights.avgKcal!),
                label: 'Avg kcal (${insights.kcalDays} days)',
              ),
              StatTile(
                value: insights.weightChange == null ? '-' : '${formatChange(insights.weightChange!)} kg',
                label: 'Weight change',
              ),
            ]),
          ],
          if (insights.focusMinutes > 0 || insights.fasts > 0) ...[
            const SizedBox(height: 16),
            _heading(context, 'Focus and fasting'),
            _row(context, [
              StatTile(value: formatSpan(Duration(minutes: insights.focusMinutes)), label: 'Focused'),
              StatTile(value: '${insights.fasts}', label: 'Fasts'),
              StatTile(
                value: insights.fasts == 0 ? '-' : formatSpan(Duration(minutes: (insights.avgFastHours * 60).round())),
                label: 'Average fast',
              ),
            ]),
          ],
          if (correlations.sleepMood != null) _correlation(
            'Sleep and mood',
            'After 7h+ of sleep your mood averages ${correlations.sleepMood!.withValue.toStringAsFixed(1)}, '
                'against ${correlations.sleepMood!.withoutValue.toStringAsFixed(1)} after shorter nights.',
          ),
          if (correlations.workoutMood != null) _correlation(
            'Workouts and mood',
            'On workout days your mood averages ${correlations.workoutMood!.withValue.toStringAsFixed(1)}, '
                'against ${correlations.workoutMood!.withoutValue.toStringAsFixed(1)} on other days.',
          ),
          if (!_month) ...[
            const SizedBox(height: 12),
            WeeklyReviewCard(weekKey: dayKey(range.from)),
          ],
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Semantics(header: true, child: Text(text, style: AppText.h3.copyWith(color: context.colors.text))),
      );

  Widget _row(BuildContext context, List<Widget> tiles) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [for (final t in tiles) Expanded(child: t)]),
      );

  Widget _correlation(String title, String text) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Callout(icon: LucideIcons.lightbulb, text: '$title: $text'),
      );
}
