import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/n_checkbox.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/progress_bar.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../data/goal_repository.dart';
import '../providers.dart';
import 'goal_form_sheet.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsProvider).value ?? const <GoalWithMilestones>[];
    final today = ref.watch(todayProvider);
    return SubPageScaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showGoalForm(context),
        icon: const Icon(LucideIcons.plus),
        label: const Text('New goal'),
      ),
      children: [
        const PageHeader(title: 'Goals', icon: LucideIcons.target, subtitle: 'Where you are heading'),
        if (goals.isEmpty)
          const EmptyState(
            icon: LucideIcons.target,
            message: 'No goals yet.\nAdd one and break it into milestones.',
          ),
        for (final g in goals) _GoalCard(item: g, today: today),
      ],
    );
  }
}

class _GoalCard extends ConsumerStatefulWidget {
  const _GoalCard({required this.item, required this.today});

  final GoalWithMilestones item;
  final DateTime today;

  @override
  ConsumerState<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends ConsumerState<_GoalCard> {
  final _newMilestone = TextEditingController();

  @override
  void dispose() {
    _newMilestone.dispose();
    super.dispose();
  }

  Future<void> _addMilestone() async {
    final text = _newMilestone.text.trim();
    if (text.isEmpty) return;
    _newMilestone.clear();
    await ref.read(goalRepositoryProvider).addMilestone(widget.item.goal.id, text);
  }

  String? _deadline() {
    final target = widget.item.goal.targetDay;
    if (target == null) return null;
    final days = parseDay(target).difference(dateOnly(widget.today)).inDays;
    final date = DateFormat('d MMM yyyy').format(parseDay(target));
    if (days < 0) return '$date, ${-days} days overdue';
    if (days == 0) return '$date, due today';
    return '$date, $days days left';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final goal = widget.item.goal;
    final repo = ref.read(goalRepositoryProvider);
    final tag = c.tag(TagColor.values[goal.color]);
    final achieved = goal.achievedAt != null;
    final deadline = _deadline();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            onTap: () => showGoalForm(context, existing: goal),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: tag.background, borderRadius: BorderRadius.circular(8)),
                child: Icon(iconFor(goal.icon), size: 18, color: tag.foreground),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(goal.title,
                      style: AppText.bodyMedium.copyWith(
                        color: c.text,
                        decoration: achieved ? TextDecoration.lineThrough : null,
                      )),
                  if (deadline != null) Text(deadline, style: AppText.small.copyWith(color: c.muted)),
                ]),
              ),
              Text('${(widget.item.progress * 100).round()}%', style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
            ]),
          ),
          const SizedBox(height: 10),
          ProgressBar(value: widget.item.progress, color: tag.foreground),
          if (goal.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(goal.note, style: AppText.small.copyWith(color: c.muted)),
          ],
          const SizedBox(height: 6),
          for (final m in widget.item.milestones)
            Row(children: [
              NCheckbox(label: m.title, value: m.done, onChanged: (v) => repo.setMilestoneDone(m.id, v)),
              Expanded(
                child: Text(m.title,
                    style: AppText.body.copyWith(
                      color: m.done ? c.muted : c.text,
                      decoration: m.done ? TextDecoration.lineThrough : null,
                    )),
              ),
              IconButton(
                tooltip: 'Remove ${m.title}',
                icon: Icon(LucideIcons.x, size: 14, color: c.muted),
                onPressed: () => repo.deleteMilestone(m.id),
              ),
            ]),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _newMilestone,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addMilestone(),
                decoration: const InputDecoration(hintText: 'Add a milestone', isDense: true, border: InputBorder.none),
              ),
            ),
            IconButton(
              tooltip: 'Add milestone',
              icon: Icon(LucideIcons.plus, size: 18, color: c.muted),
              onPressed: _addMilestone,
            ),
          ]),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => repo.setAchieved(goal.id, !achieved),
              icon: Icon(achieved ? LucideIcons.undo2 : LucideIcons.trophy, size: 14, color: c.muted),
              label: Text(achieved ? 'Reopen goal' : 'Mark as achieved',
                  style: AppText.small.copyWith(color: c.muted)),
            ),
          ),
        ]),
      ),
    );
  }
}
