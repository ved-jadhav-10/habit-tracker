import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/workouts.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/n_checkbox.dart';
import '../../body/domain/body_logic.dart';
import '../domain/workout_logic.dart';
import '../providers.dart';
import 'exercise_picker.dart';
import 'rest_bar.dart';

/// Log a workout live (when in progress) or review a finished one.
class SessionScreen extends ConsumerWidget {
  const SessionScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final session = ref.watch(sessionProvider(sessionId)).value;
    final entries = ref.watch(sessionSetsProvider(sessionId)).value ?? const <SetEntry>[];
    final repo = ref.read(workoutRepositoryProvider);

    if (session == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final live = session.finishedAt == null;
    final groups = groupByExercise(entries);

    Future<void> finish() async {
      final done = entries.where((e) => e.set.done).length;
      ref.read(restTimerProvider.notifier).stop();
      await repo.finishSession(sessionId);
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(done == 0 ? 'Workout saved' : 'Workout saved, $done sets logged')),
        );
      }
    }

    Future<void> delete() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Delete this workout?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
          ],
        ),
      );
      if (ok == true) {
        ref.read(restTimerProvider.notifier).stop();
        await repo.deleteSession(sessionId);
        if (context.mounted) Navigator.pop(context);
      }
    }

    Future<void> addExercise() async {
      final e = await showExercisePicker(context);
      if (e != null) await repo.addSet(sessionId, e.id);
    }

    return Scaffold(
      bottomNavigationBar: live ? const RestBar() : null,
      appBar: AppBar(
        title: Text(session.name),
        actions: [
          IconButton(tooltip: 'Delete workout', icon: const Icon(LucideIcons.trash2, size: 20), onPressed: delete),
          if (live)
            TextButton(
              onPressed: finish,
              child: Text('Finish', style: AppText.bodyMedium.copyWith(color: c.text)),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(children: [
              Text(DateFormat('EEE, d MMM').format(parseDay(session.day)),
                  style: AppText.small.copyWith(color: c.muted)),
              const Spacer(),
              Text(formatVolume(volume(entries.map((e) => e.set))),
                  style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
            ]),
          ),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text('No exercises yet.\nAdd one to start logging sets.',
                  textAlign: TextAlign.center, style: AppText.small.copyWith(color: c.muted)),
            ),
          for (final g in groups)
            _ExerciseBlock(
              sessionId: sessionId,
              exercise: g.exercise,
              sets: g.sets,
              live: live,
            ),
          if (live)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: OutlinedButton.icon(
                onPressed: addExercise,
                icon: const Icon(LucideIcons.plus, size: 16),
                label: const Text('Add exercise'),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExerciseBlock extends ConsumerWidget {
  const _ExerciseBlock({required this.sessionId, required this.exercise, required this.sets, required this.live});

  final String sessionId;
  final Exercise exercise;
  final List<WorkoutSet> sets;
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final repo = ref.read(workoutRepositoryProvider);
    final cardio = exercise.kind == ExerciseKind.cardio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(exercise.name, style: AppText.h3.copyWith(color: c.text))),
          Text(exercise.muscle, style: AppText.small.copyWith(color: c.muted)),
        ]),
        const SizedBox(height: 6),
        for (var i = 0; i < sets.length; i++)
          _SetRow(
            key: ValueKey(sets[i].id),
            index: i + 1,
            set: sets[i],
            exercise: exercise,
            sessionId: sessionId,
            live: live,
          ),
        if (live)
          TextButton.icon(
            onPressed: () => repo.addSet(sessionId, exercise.id),
            icon: Icon(LucideIcons.plus, size: 14, color: c.muted),
            label: Text(cardio ? 'Add effort' : 'Add set', style: AppText.small.copyWith(color: c.muted)),
          ),
      ]),
    );
  }
}

class _SetRow extends ConsumerStatefulWidget {
  const _SetRow({
    super.key,
    required this.index,
    required this.set,
    required this.exercise,
    required this.sessionId,
    required this.live,
  });

  final int index;
  final WorkoutSet set;
  final Exercise exercise;
  final String sessionId;
  final bool live;

  @override
  ConsumerState<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends ConsumerState<_SetRow> {
  late final _weight = TextEditingController(text: _fmt(widget.set.weight));
  late final _reps = TextEditingController(text: widget.set.reps == 0 ? '' : '${widget.set.reps}');
  late final _minutes = TextEditingController(text: _fmt(widget.set.minutes));
  late final _distance = TextEditingController(text: _fmt(widget.set.distanceKm));
  bool _record = false;

  static String _fmt(double v) => v == 0 ? '' : formatNumber(v);

  @override
  void initState() {
    super.initState();
    if (widget.set.done) _checkRecord();
  }

  @override
  void dispose() {
    for (final c in [_weight, _reps, _minutes, _distance]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _cardio => widget.exercise.kind == ExerciseKind.cardio;

  Future<void> _checkRecord() async {
    if (_cardio) return;
    final best = await ref
        .read(workoutRepositoryProvider)
        .previousBestWeight(widget.exercise.id, excludeSessionId: widget.sessionId);
    final record = isPersonalRecord(weight: widget.set.weight, previousBest: best);
    if (mounted && record != _record) setState(() => _record = record);
  }

  Future<void> _save({bool? done}) async {
    await ref.read(workoutRepositoryProvider).updateSet(
          widget.set.id,
          weight: parseNumber(_weight.text) ?? 0,
          reps: int.tryParse(_reps.text.trim()) ?? 0,
          minutes: parseNumber(_minutes.text) ?? 0,
          distanceKm: parseNumber(_distance.text) ?? 0,
          done: done,
        );
  }

  Widget _field(TextEditingController controller, String hint, {bool decimal = true}) {
    final what = switch (hint) {
      'kg' => 'weight in kg',
      'reps' => 'reps',
      'min' => 'minutes',
      _ => 'distance in km',
    };
    return SizedBox(
      width: 64,
      child: Semantics(
        label: 'Set ${widget.index} $what',
        child: TextField(
          controller: controller,
          enabled: widget.live,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          style: AppText.mono.copyWith(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          ),
          onChanged: (_) => _save(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = widget.set.done;

    if (!widget.live) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(width: 28, child: Text('${widget.index}', style: AppText.mono.copyWith(color: c.muted))),
          Text(describeSet(widget.set, widget.exercise.kind), style: AppText.body.copyWith(color: c.text)),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        SizedBox(width: 28, child: Text('${widget.index}', style: AppText.mono.copyWith(color: c.muted))),
        if (_cardio) ...[
          _field(_minutes, 'min'),
          const SizedBox(width: 8),
          _field(_distance, 'km'),
        ] else ...[
          _field(_weight, 'kg'),
          const SizedBox(width: 6),
          Text('x', style: AppText.small.copyWith(color: c.muted)),
          const SizedBox(width: 6),
          _field(_reps, 'reps', decimal: false),
        ],
        const SizedBox(width: 8),
        if (_record) Icon(LucideIcons.trophy, semanticLabel: 'New record', size: 16, color: c.tag(TagColor.yellow).foreground),
        const Spacer(),
        NCheckbox(
          label: 'Set ${widget.index} done',
          value: done,
          onChanged: (v) async {
            await _save(done: v);
            final rest = ref.read(restSecondsProvider);
            if (v && !_cardio && rest > 0) ref.read(restTimerProvider.notifier).start(rest);
            if (v) _checkRecord();
            if (!v && _record) setState(() => _record = false);
          },
        ),
        IconButton(
          tooltip: 'Delete set ${widget.index}',
          icon: Icon(LucideIcons.x, size: 16, color: c.muted),
          onPressed: () => ref.read(workoutRepositoryProvider).deleteSet(widget.set.id),
        ),
      ]),
    );
  }
}
