import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/progress_bar.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../domain/sleep_logic.dart';
import '../providers.dart';
import 'sleep_form_sheet.dart';


class SleepScreen extends ConsumerWidget {
  const SleepScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final logs = ref.watch(recentSleepProvider).value ?? const <SleepLog>[];
    final lastWeekFrom = dayKey(today.subtract(const Duration(days: 6)));
    final week = logs.where((l) => l.day.compareTo(lastWeekFrom) >= 0).toList();
    final goal = ref.watch(sleepGoalProvider);
    final stats = computeSleepStats(week, goalHours: goal);
    final tonight = logs.where((l) => l.day == dayKey(today)).firstOrNull;

    return SubPageScaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showSleepForm(context, day: today, existing: tonight),
        icon: const Icon(LucideIcons.bed),
        label: Text(tonight == null ? 'Log last night' : 'Edit last night'),
      ),
      children: [
        PageHeader(title: 'Sleep', icon: LucideIcons.bed, subtitle: 'Goal: ${formatHours(goal)} a night'),
        if (stats.nights == 0)
          const EmptyState(
            icon: LucideIcons.moon,
            message: 'No nights logged yet.\nTap the button to log last night.',
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Expanded(child: StatTile(value: formatHours(stats.averageHours), label: 'Average')),
              Expanded(
                child: StatTile(
                  value: '±${stats.consistencyMinutes.round()}m',
                  label: 'Bedtime spread',
                ),
              ),
              Expanded(child: StatTile(value: formatHours(stats.debtHours), label: 'Sleep debt')),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Text('Last 7 days, ${stats.nights} ${stats.nights == 1 ? 'night' : 'nights'} logged',
                style: AppText.small.copyWith(color: c.muted)),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Recent nights', style: AppText.h3.copyWith(color: c.text)),
          ),
          const SizedBox(height: 6),
          for (final log in logs.take(14))
            _NightRow(
              log: log,
              goal: goal,
              onTap: () => showSleepForm(context, day: parseDay(log.day), existing: log),
            ),
        ],
      ],
    );
  }
}

class _NightRow extends StatelessWidget {
  const _NightRow({required this.log, required this.goal, required this.onTap});
  final SleepLog log;
  final double goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hours = sleepHours(log);
    final onGoal = hours >= goal;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(children: [
          SizedBox(
            width: 64,
            child: Text(DateFormat('EEE d').format(parseDay(log.day)),
                style: AppText.small.copyWith(color: c.muted)),
          ),
          Expanded(
            child: ProgressBar(
              value: hours / 10,
              color: onGoal ? c.tag(TagColor.green).foreground : c.tag(TagColor.orange).foreground,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 64,
            child: Text(formatHours(hours),
                textAlign: TextAlign.right, style: AppText.mono.copyWith(color: c.text, fontSize: 12)),
          ),
        ]),
      ),
    );
  }
}
