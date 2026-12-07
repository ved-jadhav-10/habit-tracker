import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/habits.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/n_checkbox.dart';
import '../../../core/widgets/tag_chip.dart';
import '../domain/habit_logic.dart';
import '../providers.dart';

/// One habit row for a day: icon, name, streak, and the control for its type.
class HabitTile extends ConsumerWidget {
  const HabitTile({super.key, required this.habit, required this.day, this.onTap});

  final Habit habit;
  final DateTime day;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final key = dayKey(day);
    final value = ref.watch(habitDayLogsProvider(key)).value?[habit.id] ?? 0;
    final logs = ref.watch(habitLogsProvider(habit.id)).value ?? const <String, double>{};
    final streak = computeStreak(habit, logs, day);
    final repo = ref.read(habitRepositoryProvider);
    final tag = c.tag(TagColor.values[habit.color.clamp(0, TagColor.values.length - 1)]);

    void set(double v) => repo.setValue(habit.id, key, v < 0 ? 0 : v);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: tag.background, borderRadius: BorderRadius.circular(6)),
              child: Icon(iconFor(habit.icon), size: 18, color: tag.foreground),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(habit.name, style: AppText.bodyMedium.copyWith(color: c.text)),
                  if (streak.current > 0)
                    Row(children: [
                      Icon(LucideIcons.flame, size: 12, color: c.muted),
                      const SizedBox(width: 4),
                      Text('${streak.current} ${streak.inWeeks ? 'week' : 'day'}'
                          '${streak.current == 1 ? '' : 's'}',
                          style: AppText.small.copyWith(color: c.muted)),
                    ]),
                ],
              ),
            ),
            _control(context, value, set, c),
          ],
        ),
      ),
    );
  }

  Widget _control(BuildContext context, double value, void Function(double) set, AppColors c) {
    switch (habit.type) {
      case HabitType.check:
        return NCheckbox(label: habit.name, value: value >= 1, onChanged: (v) => set(v ? 1 : 0));
      case HabitType.avoid:
        final slipped = value > 0;
        return Semantics(
          button: true,
          label: '${habit.name}: ${slipped ? 'slipped' : 'clean'}',
          hint: slipped ? 'Mark clean' : 'Mark slipped',
          excludeSemantics: true,
          onTap: () => set(slipped ? 0 : 1),
          child: GestureDetector(
            onTap: () => set(slipped ? 0 : 1),
            child: slipped
                ? const TagChip(label: 'Slipped', color: TagColor.red)
                : const TagChip(label: 'Clean', color: TagColor.green),
          ),
        );
      case HabitType.count:
      case HabitType.duration:
        final step = stepFor(habit);
        final unit = habit.unit.isEmpty
            ? (habit.type == HabitType.duration ? 'min' : '')
            : habit.unit;
        final reached = value >= habit.target;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepButton(icon: LucideIcons.minus, label: 'Decrease ${habit.name}', onTap: () => set(value - step)),
            SizedBox(
              width: 76,
              child: Text(
                '${_fmt(value)}/${_fmt(habit.target)}${unit.isEmpty ? '' : ' $unit'}',
                textAlign: TextAlign.center,
                style: AppText.mono.copyWith(color: reached ? c.accent : c.text, fontSize: 12),
              ),
            ),
            _StepButton(icon: LucideIcons.plus, label: 'Increase ${habit.name}', onTap: () => set(value + step)),
          ],
        );
    }
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 16, color: context.colors.muted),
        ),
      ),
    );
  }
}
