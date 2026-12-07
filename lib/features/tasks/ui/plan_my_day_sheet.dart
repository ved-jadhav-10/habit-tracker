import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/n_checkbox.dart';
import '../domain/task_groups.dart';
import '../providers.dart';

/// Pick tasks from the backlog (and anything overdue) to do today.
Future<void> showPlanMyDay(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _PlanMyDaySheet(),
    );

class _PlanMyDaySheet extends ConsumerStatefulWidget {
  const _PlanMyDaySheet();

  @override
  ConsumerState<_PlanMyDaySheet> createState() => _PlanMyDaySheetState();
}

class _PlanMyDaySheetState extends ConsumerState<_PlanMyDaySheet> {
  final Set<String> _picked = {};

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final groups = groupTasks(ref.watch(allTasksProvider).value ?? const <Task>[], today);
    final candidates = [...groups.overdue, ...groups.someday];

    Future<void> add() async {
      final repo = ref.read(taskRepositoryProvider);
      for (final id in _picked) {
        await repo.schedule(id, dayKey(today));
      }
      if (context.mounted) Navigator.pop(context);
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text('Plan my day', style: AppText.h2.copyWith(color: c.text)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Pick what you will do today from your backlog.',
                style: AppText.small.copyWith(color: c.muted)),
          ),
          if (candidates.isEmpty)
            const EmptyState(icon: LucideIcons.inbox, message: 'Nothing in the backlog.\nAdd tasks to Someday first.')
          else
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final t in candidates)
                  InkWell(
                    onTap: () => setState(() => _picked.contains(t.id) ? _picked.remove(t.id) : _picked.add(t.id)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                      child: Row(children: [
                        NCheckbox(
                          label: t.title,
                          value: _picked.contains(t.id),
                          onChanged: (v) => setState(() => v ? _picked.add(t.id) : _picked.remove(t.id)),
                        ),
                        const SizedBox(width: 6),
                        Expanded(child: Text(t.title, style: AppText.body.copyWith(color: c.text))),
                        if (t.day != null) Text('Overdue', style: AppText.small.copyWith(color: c.muted)),
                      ]),
                    ),
                  ),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.text,
                  foregroundColor: c.background,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                onPressed: _picked.isEmpty ? null : add,
                child: Text(_picked.isEmpty ? 'Pick some tasks' : 'Add ${_picked.length} to today'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Small header button that opens [showPlanMyDay].
class PlanMyDayButton extends StatelessWidget {
  const PlanMyDayButton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TextButton.icon(
      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
      onPressed: () => showPlanMyDay(context),
      icon: Icon(LucideIcons.listPlus, size: 16, color: c.muted),
      label: Text('Plan my day', style: AppText.small.copyWith(color: c.muted)),
    );
  }
}
