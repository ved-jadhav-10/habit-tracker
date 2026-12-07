import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/settings/providers.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/property_row.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../domain/fasting_logic.dart';
import '../providers.dart';

class FastingScreen extends ConsumerWidget {
  const FastingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final active = ref.watch(activeFastProvider).value;
    final history = ref.watch(fastHistoryProvider).value ?? const <Fast>[];
    final plan = ref.watch(fastingPlanProvider);
    final stats = computeFastingStats(history, DateTime.now());

    return SubPageScaffold(
      children: [
        PageHeader(
          title: 'Fasting',
          icon: LucideIcons.hourglass,
          subtitle: active == null ? 'Plan ${planLabel(plan)}' : 'Fasting now, aiming for ${active.targetHours}h',
        ),
        if (active != null)
          _ActiveFast(fast: active)
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('FASTING WINDOW', style: AppText.label.copyWith(color: c.muted)),
              const SizedBox(height: 8),
              ChoiceChips<int>(
                options: fastingPlans,
                selected: {plan},
                labelOf: planLabel,
                onTap: (h) => ref.read(settingsRepositoryProvider).set('fasting_plan', '$h'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: _PrimaryButton(
                  label: 'Start fast',
                  onPressed: () => ref.read(fastingRepositoryProvider).start(at: readTime(ref), targetHours: plan),
                ),
              ),
            ]),
          ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(child: StatTile(value: '${stats.lastWeek}', label: 'This week')),
            Expanded(child: StatTile(value: formatSpan(Duration(minutes: (stats.averageHours * 60).round())), label: 'Average')),
            Expanded(child: StatTile(value: '${(stats.hitRate * 100).round()}%', label: 'Reached goal')),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
          child: Text('History', style: AppText.h3.copyWith(color: c.text)),
        ),
        if (history.isEmpty)
          const EmptyState(icon: LucideIcons.hourglass, message: 'No fasts yet.\nPick a window and start one.')
        else
          for (final f in history.take(30)) _FastRow(fast: f),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: c.text,
        foregroundColor: c.background,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// The running fast: a live ring, start and goal times, and the end button.
class _ActiveFast extends ConsumerWidget {
  const _ActiveFast({required this.fast});

  final Fast fast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = currentTime(ref);
    final repo = ref.read(fastingRepositoryProvider);
    final length = fastLength(fast, now);
    final done = reachedTarget(fast, now);
    final left = fastGoalTime(fast).difference(now);
    final when = DateFormat('EEE HH:mm');

    Future<void> editStart() async {
      final picked = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(fast.startedAt));
      if (picked == null) return;
      var start = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
      // A time later than now means the fast started yesterday.
      if (start.isAfter(now)) start = start.subtract(const Duration(days: 1));
      await repo.edit(fast.id, startedAt: start);
    }

    Future<void> end() async {
      final messenger = ScaffoldMessenger.of(context);
      await repo.end(fast.id, now);
      messenger.showSnackBar(SnackBar(content: Text('Fast saved: ${formatSpan(length)}')));
    }

    Future<void> cancel() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Cancel this fast?'),
          content: const Text('It will not be saved.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep going')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel fast')),
          ],
        ),
      );
      if (ok == true) await repo.delete(fast.id);
    }

    return Column(children: [
      const SizedBox(height: 8),
      ProgressRing(
        value: fastProgress(fast, now),
        done: done,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(done ? 'Goal reached' : 'Elapsed', style: AppText.small.copyWith(color: c.muted)),
          const SizedBox(height: 4),
          Text(formatClockLong(length),
              style: AppText.mono.copyWith(color: c.text, fontSize: 32, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(done ? '${formatSpan(-left)} past ${fast.targetHours}h' : '${formatSpan(left)} to go',
              style: AppText.small.copyWith(color: c.muted)),
        ]),
      ),
      const SizedBox(height: 16),
      PropertyRow(
        icon: LucideIcons.play,
        label: 'Started',
        value: Text(when.format(fast.startedAt), style: AppText.body.copyWith(color: c.text)),
        onTap: editStart,
      ),
      PropertyRow(
        icon: LucideIcons.flag,
        label: 'Goal',
        value: Text(when.format(fastGoalTime(fast)), style: AppText.body.copyWith(color: c.text)),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Row(children: [
          TextButton(
            onPressed: cancel,
            child: Text('Cancel', style: AppText.bodyMedium.copyWith(color: c.muted)),
          ),
          const SizedBox(width: 8),
          Expanded(child: _PrimaryButton(label: 'End fast', onPressed: end)),
        ]),
      ),
    ]);
  }
}

class _FastRow extends ConsumerWidget {
  const _FastRow({required this.fast});

  final Fast fast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final length = fastLength(fast, fast.endedAt!);
    final hit = reachedTarget(fast, fast.endedAt!);
    return InkWell(
      onLongPress: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Delete this fast?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
            ],
          ),
        );
        if (ok == true) await ref.read(fastingRepositoryProvider).delete(fast.id);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(children: [
          Icon(hit ? LucideIcons.circleCheck : LucideIcons.circle,
              semanticLabel: hit ? 'Goal reached' : 'Goal not reached',
              size: 18, color: hit ? c.tag(TagColor.green).foreground : c.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(DateFormat('EEE d MMM').format(fast.startedAt),
                style: AppText.body.copyWith(color: c.text)),
          ),
          Text(formatSpan(length), style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
          const SizedBox(width: 6),
          Text('/ ${fast.targetHours}h', style: AppText.small.copyWith(color: c.muted)),
        ]),
      ),
    );
  }
}
