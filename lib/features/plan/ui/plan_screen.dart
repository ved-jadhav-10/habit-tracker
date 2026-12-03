import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/toggle_section.dart';
import '../../schedule/ui/schedule_view.dart';
import '../../tasks/domain/task_groups.dart';
import '../../tasks/providers.dart';
import '../../tasks/ui/plan_my_day_sheet.dart';
import '../../tasks/ui/quick_add_task.dart';
import '../../tasks/ui/task_board.dart';
import '../../tasks/ui/task_detail_sheet.dart';
import '../../tasks/ui/task_tile.dart';

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  _PlanView _view = _PlanView.list;

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final tasks = ref.watch(allTasksProvider).value ?? const <Task>[];
    final groups = groupTasks(tasks, today);
    final todayKey = dayKey(today);

    Widget list(List<Task> items) => Column(
          children: [
            for (final t in items)
              TaskTile(
                task: t,
                today: today,
                onTap: () => showTaskDetail(context, t),
              ),
          ],
        );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const PageHeader(title: 'Plan', icon: LucideIcons.calendarDays, subtitle: 'Tasks, to-dos and schedule'),
          _PlanSwitch(view: _view, onChanged: (v) => setState(() => _view = v)),
          if (_view == _PlanView.schedule)
            const ScheduleView()
          else if (_view == _PlanView.board)
            const TaskBoard()
          else ...[
          if (groups.overdue.isNotEmpty)
            ToggleSection(title: 'Overdue (${groups.overdue.length})', child: list(groups.overdue)),
          ToggleSection(
            title: 'Today',
            trailing: const PlanMyDayButton(),
            child: Column(children: [
              list(groups.today),
              QuickAddTask(day: todayKey),
            ]),
          ),
          if (groups.upcoming.isNotEmpty)
            ToggleSection(title: 'Upcoming', child: _upcoming(groups.upcoming, context, today)),
          ToggleSection(
            title: 'Someday',
            child: Column(children: [
              if (groups.someday.isEmpty)
                const EmptyState(
                  icon: LucideIcons.listTodo,
                  message: 'Your backlog is empty.\nAdd things you want to do eventually.',
                )
              else
                list(groups.someday),
              const QuickAddTask(hint: 'Add to backlog'),
            ]),
          ),
          if (groups.done.isNotEmpty)
            ToggleSection(
              title: 'Done (${groups.done.length})',
              initiallyOpen: false,
              child: list(groups.done.take(30).toList()),
            ),
          ],
        ],
      ),
    );
  }

  /// Upcoming tasks with a small date heading above each day.
  Widget _upcoming(List<Task> tasks, BuildContext context, DateTime today) {
    final c = context.colors;
    final children = <Widget>[];
    String? lastDay;
    for (final t in tasks) {
      if (t.day != lastDay) {
        lastDay = t.day;
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 2),
          child: Text(
            DateFormat('EEE, d MMM').format(parseDay(t.day!)),
            style: AppText.label.copyWith(color: c.muted),
          ),
        ));
      }
      children.add(TaskTile(task: t, today: today, onTap: () => showTaskDetail(context, t)));
    }
    return Column(children: children);
  }
}

enum _PlanView { list, board, schedule }

class _PlanSwitch extends StatelessWidget {
  const _PlanSwitch({required this.view, required this.onChanged});
  final _PlanView view;
  final ValueChanged<_PlanView> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ChoiceChips<_PlanView>(
          options: _PlanView.values,
          selected: {view},
          labelOf: (v) => switch (v) {
            _PlanView.list => 'Tasks',
            _PlanView.board => 'Board',
            _PlanView.schedule => 'Schedule',
          },
          onTap: onChanged,
        ),
      ),
    );
  }
}
