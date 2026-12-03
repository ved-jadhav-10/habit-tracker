import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../data/workout_repository.dart';
import '../providers.dart';
import 'exercise_picker.dart';

const _weekdayLetters = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Create a routine, or edit [existing].
Future<void> showRoutineForm(BuildContext context, {RoutineWithExercises? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => RoutineFormSheet(existing: existing),
  );
}

class _Draft {
  _Draft(this.exercise, this.sets, this.reps);
  final Exercise exercise;
  int sets;
  int reps;
}

class RoutineFormSheet extends ConsumerStatefulWidget {
  const RoutineFormSheet({super.key, this.existing});

  final RoutineWithExercises? existing;

  @override
  ConsumerState<RoutineFormSheet> createState() => _RoutineFormSheetState();
}

class _RoutineFormSheetState extends ConsumerState<RoutineFormSheet> {
  late final _name = TextEditingController(text: widget.existing?.routine.name ?? '');
  late int _mask = widget.existing?.routine.weekdayMask ?? 0;
  late final List<_Draft> _items = [
    for (final i in widget.existing?.items ?? const <RoutineItem>[])
      _Draft(i.exercise, i.item.targetSets, i.item.targetReps),
  ];
  bool _nameError = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _addExercise() async {
    final e = await showExercisePicker(context);
    if (e != null) setState(() => _items.add(_Draft(e, 3, 10)));
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    await ref.read(workoutRepositoryProvider).saveRoutine(
      id: widget.existing?.routine.id,
      name: name,
      icon: widget.existing?.routine.icon ?? 'dumbbell',
      color: widget.existing?.routine.color ?? 0,
      weekdayMask: _mask,
      items: [for (final d in _items) (exerciseId: d.exercise.id, sets: d.sets, reps: d.reps)],
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(workoutRepositoryProvider).deleteRoutine(widget.existing!.routine.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = AppText.label.copyWith(color: c.muted);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                autofocus: widget.existing == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Routine name, e.g. Push day',
                  errorText: _nameError ? 'Give it a name' : null,
                ),
                onChanged: (_) {
                  if (_nameError) setState(() => _nameError = false);
                },
              ),
              const SizedBox(height: 16),
              Text('PLANNED ON', style: label),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (var i = 0; i < 7; i++)
                  FilterChip(
                    label: Text(_weekdayLetters[i]),
                    selected: _mask & (1 << i) != 0,
                    onSelected: (_) => setState(() => _mask ^= 1 << i),
                  ),
              ]),
              const SizedBox(height: 16),
              Text('EXERCISES', style: label),
              const SizedBox(height: 4),
              for (var i = 0; i < _items.length; i++)
                _ExerciseRow(
                  draft: _items[i],
                  onChanged: () => setState(() {}),
                  onRemove: () => setState(() => _items.removeAt(i)),
                ),
              TextButton.icon(
                onPressed: _addExercise,
                icon: Icon(LucideIcons.plus, size: 16, color: c.text),
                label: Text('Add exercise', style: AppText.bodyMedium.copyWith(color: c.text)),
              ),
              const SizedBox(height: 12),
              Row(children: [
                if (widget.existing != null)
                  TextButton.icon(
                    onPressed: _delete,
                    icon: Icon(LucideIcons.trash2, size: 16, color: c.tag(TagColor.red).foreground),
                    label: Text('Delete',
                        style: AppText.bodyMedium.copyWith(color: c.tag(TagColor.red).foreground)),
                  ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.text,
                    foregroundColor: c.background,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: _save,
                  child: const Text('Save'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({required this.draft, required this.onChanged, required this.onRemove});
  final _Draft draft;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(draft.exercise.name, style: AppText.body.copyWith(color: c.text)),
            Row(children: [
              _Stepper(
                label: 'sets',
                value: draft.sets,
                onChanged: (v) {
                  draft.sets = v;
                  onChanged();
                },
              ),
              const SizedBox(width: 12),
              _Stepper(
                label: 'reps',
                value: draft.reps,
                onChanged: (v) {
                  draft.reps = v;
                  onChanged();
                },
              ),
            ]),
          ]),
        ),
        IconButton(
          tooltip: 'Remove ${draft.exercise.name}',
          icon: Icon(LucideIcons.x, size: 16, color: c.muted),
          onPressed: onRemove,
        ),
      ]),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.onChanged});
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      InkWell(
        onTap: value > 1 ? () => onChanged(value - 1) : null,
        child: Semantics(
          label: 'Fewer $label',
          button: true,
          child: Padding(padding: const EdgeInsets.all(4), child: Icon(LucideIcons.minus, size: 14, color: c.muted)),
        ),
      ),
      Text('$value $label', style: AppText.small.copyWith(color: c.text)),
      InkWell(
        onTap: value < 99 ? () => onChanged(value + 1) : null,
        child: Semantics(
          label: 'More $label',
          button: true,
          child: Padding(padding: const EdgeInsets.all(4), child: Icon(LucideIcons.plus, size: 14, color: c.muted)),
        ),
      ),
    ]);
  }
}
