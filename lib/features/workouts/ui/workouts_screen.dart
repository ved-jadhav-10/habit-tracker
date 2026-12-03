import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../data/workout_repository.dart';
import '../domain/workout_logic.dart';
import '../providers.dart';
import 'routine_form_sheet.dart';
import 'session_screen.dart';

class WorkoutsScreen extends ConsumerWidget {
  const WorkoutsScreen({super.key});

  Future<void> _start(BuildContext context, WidgetRef ref, DateTime today, {RoutineWithExercises? routine}) async {
    final id = await ref.read(workoutRepositoryProvider).startSession(day: dayKey(today), routine: routine);
    if (context.mounted) _open(context, id);
  }

  void _open(BuildContext context, String sessionId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SessionScreen(sessionId: sessionId)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final routines = ref.watch(routinesProvider).value ?? const <RoutineWithExercises>[];
    final sessions = ref.watch(recentSessionsProvider).value ?? const <WorkoutSession>[];
    final weekFrom = dayKey(startOfWeek(today));
    final weekSets = ref.watch(_weekSetsProvider(weekFrom)).value ?? const <SetEntry>[];

    final inProgress = sessions.where((s) => s.finishedAt == null).firstOrNull;
    final finished = sessions.where((s) => s.finishedAt != null).toList();
    final thisWeek = finished.where((s) => s.day.compareTo(weekFrom) >= 0).length;
    final planned = routines.where((r) => isPlannedOn(r.routine, today)).toList();

    return SubPageScaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: inProgress != null ? () => _open(context, inProgress.id) : () => _start(context, ref, today),
        icon: Icon(inProgress != null ? LucideIcons.play : LucideIcons.dumbbell),
        label: Text(inProgress != null ? 'Resume workout' : 'Start workout'),
      ),
      children: [
        const PageHeader(title: 'Workouts', icon: LucideIcons.dumbbell, subtitle: 'Routines and training log'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(child: StatTile(value: '$thisWeek', label: 'Workouts this week')),
            Expanded(child: StatTile(value: formatVolume(volume(weekSets.map((e) => e.set))), label: 'Volume this week')),
          ]),
        ),
        const SizedBox(height: 16),
        for (final r in planned)
          if (inProgress == null)
            _PlannedCard(routine: r, onStart: () => _start(context, ref, today, routine: r)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
          child: Row(children: [
            Expanded(child: Text('Routines', style: AppText.h3.copyWith(color: c.text))),
            IconButton(
              tooltip: 'New routine',
              icon: Icon(LucideIcons.plus, size: 20, color: c.text),
              onPressed: () => showRoutineForm(context),
            ),
          ]),
        ),
        if (routines.isEmpty)
          const EmptyState(
            icon: LucideIcons.listChecks,
            message: 'No routines yet.\nCreate one like Push, Pull or Legs.',
          ),
        for (final r in routines)
          _RoutineRow(
            routine: r,
            onTap: () => showRoutineForm(context, existing: r),
            onStart: inProgress != null ? null : () => _start(context, ref, today, routine: r),
          ),
        if (finished.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text('History', style: AppText.h3.copyWith(color: c.text)),
          ),
          for (final s in finished.take(20)) _SessionRow(session: s, onTap: () => _open(context, s.id)),
        ],
      ],
    );
  }
}

final _weekSetsProvider = StreamProvider.family<List<SetEntry>, String>(
  (ref, from) => ref.watch(workoutRepositoryProvider).watchSetsSince(from),
);

class _PlannedCard extends StatelessWidget {
  const _PlannedCard({required this.routine, required this.onStart});
  final RoutineWithExercises routine;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.border),
        ),
        child: Row(children: [
          Icon(LucideIcons.calendarCheck, size: 20, color: c.text),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Planned for today', style: AppText.small.copyWith(color: c.muted)),
              Text(routine.routine.name, style: AppText.bodyMedium.copyWith(color: c.text)),
            ]),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.text,
              foregroundColor: c.background,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: onStart,
            child: const Text('Start'),
          ),
        ]),
      ),
    );
  }
}

class _RoutineRow extends StatelessWidget {
  const _RoutineRow({required this.routine, required this.onTap, required this.onStart});
  final RoutineWithExercises routine;
  final VoidCallback onTap;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final planned = [
      for (var i = 0; i < 7; i++)
        if (routine.routine.weekdayMask & (1 << i) != 0) days[i],
    ];
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(children: [
          Icon(LucideIcons.dumbbell, size: 18, color: c.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(routine.routine.name, style: AppText.bodyMedium.copyWith(color: c.text)),
              Text(
                [
                  '${routine.items.length} exercises',
                  if (planned.isNotEmpty) planned.join(' '),
                ].join(' · '),
                style: AppText.small.copyWith(color: c.muted),
              ),
            ]),
          ),
          IconButton(
            tooltip: 'Start ${routine.routine.name}',
            icon: Icon(LucideIcons.play, size: 18, color: onStart == null ? c.border : c.text),
            onPressed: onStart,
          ),
        ]),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, required this.onTap});
  final WorkoutSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final minutes = sessionMinutes(session);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(session.name, style: AppText.bodyMedium.copyWith(color: c.text)),
              Text(DateFormat('EEE, d MMM').format(parseDay(session.day)),
                  style: AppText.small.copyWith(color: c.muted)),
            ]),
          ),
          if (minutes > 0) Text('$minutes min', style: AppText.mono.copyWith(color: c.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}
