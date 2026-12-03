import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tasks.dart';
import '../../../core/settings/providers.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../tasks/providers.dart';
import '../domain/focus_logic.dart';
import '../providers.dart';

class FocusScreen extends ConsumerWidget {
  const FocusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final active = ref.watch(activeFocusProvider).value;
    final recent = ref.watch(recentFocusProvider).value ?? const <FocusSession>[];
    final todayKey = ref.watch(todayKeyProvider);
    final today = recent.where((s) => s.day == todayKey);

    return SubPageScaffold(
      children: [
        PageHeader(
          title: 'Focus',
          icon: LucideIcons.focus,
          subtitle: 'Today: ${formatSpan(Duration(minutes: totalFocus(today)))} focused',
        ),
        if (active != null) _ActiveFocus(session: active) else const _StartFocus(),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(child: StatTile(value: formatSpan(Duration(minutes: totalFocus(today))), label: 'Today')),
            Expanded(child: StatTile(value: formatSpan(Duration(minutes: totalFocus(recent))), label: 'Last 7 days')),
            Expanded(child: StatTile(value: '${recent.length}', label: 'Blocks')),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
          child: Text('Recent', style: AppText.h3.copyWith(color: c.text)),
        ),
        if (recent.isEmpty)
          const EmptyState(icon: LucideIcons.focus, message: 'No focus blocks yet.\nPick a length and start one.')
        else
          for (final s in recent)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(children: [
                SizedBox(
                  width: 92,
                  child: Text(DateFormat('EEE HH:mm').format(s.startedAt), style: AppText.small.copyWith(color: c.muted)),
                ),
                Expanded(
                  child: Text(s.label.isEmpty ? 'Focus' : s.label,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body.copyWith(color: c.text)),
                ),
                Text('${focusedMinutes(s)} min', style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
              ]),
            ),
      ],
    );
  }
}

class _StartFocus extends ConsumerStatefulWidget {
  const _StartFocus();

  @override
  ConsumerState<_StartFocus> createState() => _StartFocusState();
}

class _StartFocusState extends ConsumerState<_StartFocus> {
  final _label = TextEditingController();
  String? _taskId;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final length = ref.watch(focusLengthProvider);
    final tasks = (ref.watch(tasksForDayProvider(ref.watch(todayKeyProvider))).value ?? const <Task>[])
        .where((t) => t.status != TaskStatus.done)
        .take(6)
        .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('LENGTH', style: AppText.label.copyWith(color: c.muted)),
        const SizedBox(height: 8),
        ChoiceChips<int>(
          options: focusLengths,
          selected: {length},
          labelOf: (m) => '$m min',
          onTap: (m) => ref.read(settingsRepositoryProvider).set('focus_minutes', '$m'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _label,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'What are you working on?'),
          onChanged: (_) {
            if (_taskId != null) setState(() => _taskId = null);
          },
        ),
        if (tasks.isNotEmpty) ...[
          const SizedBox(height: 10),
          ChoiceChips<Task>(
            options: tasks,
            selected: {...tasks.where((t) => t.id == _taskId)},
            labelOf: (t) => t.title,
            onTap: (t) => setState(() {
              _taskId = _taskId == t.id ? null : t.id;
              _label.text = _taskId == null ? '' : t.title;
            }),
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: c.text,
              foregroundColor: c.background,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            icon: const Icon(LucideIcons.play, size: 16),
            label: const Text('Start focus'),
            onPressed: () => ref.read(focusRepositoryProvider).start(
                  at: readTime(ref),
                  minutes: length,
                  taskId: _taskId,
                  label: _label.text.trim(),
                ),
          ),
        ),
      ]),
    );
  }
}

/// The running block: a countdown that saves itself when time is up.
class _ActiveFocus extends ConsumerStatefulWidget {
  const _ActiveFocus({required this.session});

  final FocusSession session;

  @override
  ConsumerState<_ActiveFocus> createState() => _ActiveFocusState();
}

class _ActiveFocusState extends ConsumerState<_ActiveFocus> {
  bool _finishing = false;

  Future<void> _finish(DateTime at, {required bool complete}) async {
    if (_finishing) return;
    _finishing = true;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(focusRepositoryProvider);
    final s = widget.session;
    final minutes = focusedMinutes(s, at);
    if (minutes < 1 && !complete) {
      await repo.discard(s.id);
      return;
    }
    await repo.finish(s.id, at);
    if (complete) HapticFeedback.heavyImpact();
    messenger.showSnackBar(SnackBar(content: Text(complete ? 'Focus block done' : 'Saved $minutes min of focus')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = widget.session;
    final now = currentTime(ref);
    final left = focusRemaining(s, now);
    if (left == Duration.zero && !_finishing) {
      // Time is up, possibly while the app was closed: save it as a full block.
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish(focusEnd(s), complete: true));
    }

    return Column(children: [
      const SizedBox(height: 8),
      ProgressRing(
        value: focusProgress(s, now),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.label.isEmpty ? 'Focus' : s.label,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small.copyWith(color: c.muted)),
          const SizedBox(height: 4),
          Text(formatClockLong(left),
              style: AppText.mono.copyWith(color: c.text, fontSize: 36, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text('of ${s.plannedMinutes} min', style: AppText.small.copyWith(color: c.muted)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Row(children: [
          TextButton(
            onPressed: () {
              _finishing = true;
              ref.read(focusRepositoryProvider).discard(s.id);
            },
            child: Text('Discard', style: AppText.bodyMedium.copyWith(color: c.muted)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.text,
                foregroundColor: c.background,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
              onPressed: () => _finish(readTime(ref), complete: false),
              child: const Text('Stop and save'),
            ),
          ),
        ]),
      ),
    ]);
  }
}
