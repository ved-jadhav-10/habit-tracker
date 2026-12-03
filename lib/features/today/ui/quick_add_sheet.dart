import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/tables/food.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../body/ui/body_form_sheet.dart';
import '../../finance/ui/transaction_form_sheet.dart';
import '../../food/ui/add_food_screen.dart';
import '../../habits/ui/habit_form_sheet.dart';
import '../../mood/ui/mood_form_sheet.dart';
import '../../schedule/ui/event_form_sheet.dart';
import '../../sleep/ui/sleep_form_sheet.dart';
import '../../tasks/providers.dart';

/// One thing the "+" menu can add. [module] hides it when that Track page is off.
class _Entry {
  const _Entry(this.label, this.icon, this.action, {this.module});

  final String label;
  final IconData icon;
  final void Function(BuildContext context, DateTime today) action;
  final String? module;
}

/// Meal that fits the time of day.
MealType mealForTime(DateTime now) => switch (now.hour) {
      < 11 => MealType.breakfast,
      < 16 => MealType.lunch,
      < 21 => MealType.dinner,
      _ => MealType.snack,
    };

final _entries = [
  _Entry('Task', LucideIcons.squareCheck, (c, d) => _addTask(c, d)),
  _Entry('Habit', LucideIcons.circleCheck, (c, _) => showHabitForm(c), module: 'habits'),
  _Entry('Event', LucideIcons.calendarPlus, (c, d) => showEventForm(c, day: d)),
  _Entry('Meal', LucideIcons.utensils, (c, d) => Navigator.of(c).push(MaterialPageRoute<void>(
      builder: (_) => AddFoodScreen(day: dayKey(d), meal: mealForTime(DateTime.now())))), module: 'food'),
  _Entry('Workout', LucideIcons.dumbbell, (c, _) => c.push('/track/workouts'), module: 'workouts'),
  _Entry('Sleep', LucideIcons.bed, (c, d) => showSleepForm(c, day: d), module: 'sleep'),
  _Entry('Mood', LucideIcons.smile, (c, d) => showMoodForm(c, day: d), module: 'mood'),
  _Entry('Weight', LucideIcons.scale, (c, d) => showBodyForm(c, day: d), module: 'body'),
  _Entry('Expense', LucideIcons.wallet, (c, d) => showTransactionForm(c, day: d), module: 'finance'),
  _Entry('Fast', LucideIcons.hourglass, (c, _) => c.push('/track/fasting'), module: 'fasting'),
  _Entry('Focus', LucideIcons.focus, (c, _) => c.push('/track/focus'), module: 'focus'),
];

Future<void> _addTask(BuildContext context, DateTime today) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final title = await showDialog<String>(context: context, builder: (_) => const _NewTaskDialog());
  if (title == null || title.trim().isEmpty) return;
  await container.read(taskRepositoryProvider).create(title: title.trim(), day: dayKey(today));
}

/// The "+" menu on Today: add anything from one place.
Future<void> showQuickAdd(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      builder: (_) => _QuickAddSheet(parent: context),
    );

class _QuickAddSheet extends ConsumerWidget {
  const _QuickAddSheet({required this.parent});

  /// The screen that opened the menu; actions run there once the menu closes.
  final BuildContext parent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final hidden = ref.watch(hiddenModulesProvider);
    final today = ref.watch(todayProvider);
    final entries = _entries.where((e) => e.module == null || !hidden.contains(e.module));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: Text('Add', style: AppText.h2.copyWith(color: c.text)),
          ),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1,
            children: [
              for (final e in entries)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    Navigator.pop(context);
                    e.action(parent, today);
                  },
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(e.icon, size: 22, color: c.text),
                    const SizedBox(height: 6),
                    Text(e.label, style: AppText.small.copyWith(color: c.text)),
                  ]),
                ),
            ],
          ),
        ]),
      ),
    );
  }
}

/// Asks for a task title. Owns its text controller so it outlives the closing animation.
class _NewTaskDialog extends StatefulWidget {
  const _NewTaskDialog();

  @override
  State<_NewTaskDialog> createState() => _NewTaskDialogState();
}

class _NewTaskDialogState extends State<_NewTaskDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New task for today'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'What needs doing?'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, _controller.text), child: const Text('Add')),
      ],
    );
  }
}
