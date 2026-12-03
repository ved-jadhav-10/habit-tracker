import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/seed/exercise_seed.dart';
import '../../../core/db/tables/workouts.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/choice_chips.dart';
import '../providers.dart';

/// Pick an exercise from the library, or create a new one. Returns the exercise.
Future<Exercise?> showExercisePicker(BuildContext context) {
  return showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ExercisePicker(),
  );
}

class _ExercisePicker extends ConsumerStatefulWidget {
  const _ExercisePicker();

  @override
  ConsumerState<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends ConsumerState<_ExercisePicker> {
  final _query = TextEditingController();
  String? _muscle;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _query.text.trim();
    if (name.isEmpty) return;
    final muscle = _muscle ?? 'other';
    final exercise = await ref.read(workoutRepositoryProvider).createExercise(
          name: name,
          muscle: muscle,
          kind: muscle == 'cardio' ? ExerciseKind.cardio : ExerciseKind.strength,
        );
    if (mounted) Navigator.pop(context, exercise);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = ref.watch(exercisesProvider).value ?? const <Exercise>[];
    final q = _query.text.trim().toLowerCase();
    final shown = all
        .where((e) => (_muscle == null || e.muscle == _muscle) && (q.isEmpty || e.name.toLowerCase().contains(q)))
        .toList();
    final exact = all.any((e) => e.name.toLowerCase() == q);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.8,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: TextField(
                controller: _query,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search exercises',
                  prefixIcon: Icon(LucideIcons.search, size: 18, color: c.muted),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  ChoiceChips<String?>(
                    options: [null, ...muscleGroups],
                    selected: {_muscle},
                    labelOf: (m) => m ?? 'All',
                    onTap: (m) => setState(() => _muscle = m),
                  ),
                ],
              ),
            ),
            if (q.isNotEmpty && !exact)
              InkWell(
                onTap: _create,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(children: [
                    Icon(LucideIcons.plus, size: 18, color: c.text),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Create "${_query.text.trim()}"${_muscle == null ? '' : ' ($_muscle)'}',
                          style: AppText.bodyMedium.copyWith(color: c.text)),
                    ),
                  ]),
                ),
              ),
            Expanded(
              child: ListView(children: [
                for (final e in shown)
                  ListTile(
                    title: Text(e.name, style: AppText.body.copyWith(color: c.text)),
                    subtitle: Text(e.muscle, style: AppText.small.copyWith(color: c.muted)),
                    onTap: () => Navigator.pop(context, e),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
