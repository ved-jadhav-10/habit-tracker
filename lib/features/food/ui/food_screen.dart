import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/tables/food.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/progress_bar.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../domain/nutrition.dart';
import '../providers.dart';
import 'add_food_screen.dart';
import 'goals_sheet.dart';
import 'serving_sheet.dart';

class FoodScreen extends ConsumerStatefulWidget {
  const FoodScreen({super.key});

  @override
  ConsumerState<FoodScreen> createState() => _FoodScreenState();
}

class _FoodScreenState extends ConsumerState<FoodScreen> {
  DateTime? _selected;

  void _openAdd(DateTime day, MealType meal) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddFoodScreen(day: dayKey(day), meal: meal),
      ),
    );
  }

  Future<void> _saveMeal(List<FoodEntry> items, MealType meal) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: 'My ${mealNames[meal]!.toLowerCase()}'),
    );
    if (name == null || name.trim().isEmpty) return;
    await ref.read(foodRepositoryProvider).saveMeal(name.trim(), [
      for (final e in items) (food: e.food, servings: e.log.servings),
    ]);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved "${name.trim()}"')));
    }
  }

  Future<void> _editEntry(FoodEntry e) async {
    final servings = await showServingSheet(context, food: e.food, initial: e.log.servings, actionLabel: 'Update');
    if (servings != null) {
      await ref.read(foodRepositoryProvider).setServings(e.log.id, servings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final day = _selected ?? dateOnly(today);
    final entries = ref.watch(foodDayProvider(dayKey(day))).value ?? const <FoodEntry>[];
    final goals = ref.watch(foodGoalsProvider);
    final total = totalOf(entries);
    final meals = byMeal(entries);
    final isToday = isSameDay(day, today);

    void shift(int days) => setState(() => _selected = DateTime(day.year, day.month, day.day + days));

    return SubPageScaffold(
      actions: [
        IconButton(
          tooltip: 'Daily goals',
          icon: const Icon(LucideIcons.target, size: 20),
          onPressed: () => showGoalsSheet(context),
        ),
      ],
      children: [
        const PageHeader(title: 'Food', icon: LucideIcons.utensils, subtitle: 'Meals and macros'),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Previous day',
                icon: Icon(LucideIcons.chevronLeft, size: 18, color: c.muted),
                onPressed: () => shift(-1),
              ),
              Expanded(
                child: Text(
                  isToday ? 'Today' : DateFormat('EEEE, d MMM').format(day),
                  textAlign: TextAlign.center,
                  style: AppText.h3.copyWith(color: c.text),
                ),
              ),
              IconButton(
                tooltip: 'Next day',
                icon: Icon(LucideIcons.chevronRight, size: 18, color: c.muted),
                onPressed: () => shift(1),
              ),
            ],
          ),
        ),
        _Summary(total: total, goals: goals),
        const SizedBox(height: 8),
        for (final meal in MealType.values)
          _MealSection(
            name: mealNames[meal]!,
            entries: meals[meal]!,
            onAdd: () => _openAdd(day, meal),
            onSaveMeal: meals[meal]!.isEmpty ? null : () => _saveMeal(meals[meal]!, meal),
            onEdit: _editEntry,
            onDelete: (e) => ref.read(foodRepositoryProvider).deleteLog(e.log.id),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.total, required this.goals});
  final Nutrition total;
  final FoodGoals goals;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final left = goals.kcal - total.kcal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(whole(total.kcal), style: AppText.monoLarge.copyWith(color: c.text)),
                const SizedBox(width: 6),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      'of ${whole(goals.kcal)} kcal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(color: c.muted),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      left >= 0 ? '${whole(left)} left' : '${whole(-left)} over',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(color: left >= 0 ? c.muted : c.tag(TagColor.red).foreground),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ProgressBar(value: goals.kcal == 0 ? 0 : total.kcal / goals.kcal),
            const SizedBox(height: 14),
            Row(
              children: [
                _MacroBar('Protein', total.protein, goals.protein),
                const SizedBox(width: 12),
                _MacroBar('Carbs', total.carbs, goals.carbs),
                const SizedBox(width: 12),
                _MacroBar('Fat', total.fat, goals.fat),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar(this.label, this.value, this.goal);
  final String label;
  final double value;
  final double goal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.small.copyWith(color: c.muted)),
          const SizedBox(height: 2),
          Text('${whole(value)} / ${whole(goal)} g', style: AppText.mono.copyWith(color: c.text, fontSize: 12)),
          const SizedBox(height: 4),
          ProgressBar(value: goal == 0 ? 0 : value / goal, color: c.tag(TagColor.blue).foreground),
        ],
      ),
    );
  }
}

class _MealSection extends StatelessWidget {
  const _MealSection({
    required this.name,
    required this.entries,
    required this.onAdd,
    required this.onSaveMeal,
    required this.onEdit,
    required this.onDelete,
  });

  final String name;
  final List<FoodEntry> entries;
  final VoidCallback onAdd;
  final VoidCallback? onSaveMeal;
  final ValueChanged<FoodEntry> onEdit;
  final ValueChanged<FoodEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final kcal = totalOf(entries).kcal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(name, style: AppText.h3.copyWith(color: c.text)),
              ),
              if (entries.isNotEmpty)
                Text('${whole(kcal)} kcal', style: AppText.mono.copyWith(color: c.muted, fontSize: 12)),
              if (onSaveMeal != null)
                IconButton(
                  tooltip: 'Save $name as a meal',
                  icon: Icon(LucideIcons.bookmarkPlus, size: 18, color: c.muted),
                  onPressed: onSaveMeal,
                ),
              IconButton(
                tooltip: 'Add to $name',
                icon: Icon(LucideIcons.plus, size: 20, color: c.text),
                onPressed: onAdd,
              ),
            ],
          ),
        ),
        for (final e in entries)
          Dismissible(
            key: ValueKey(e.log.id),
            direction: DismissDirection.endToStart,
            background: Container(
              color: c.tag(TagColor.red).background,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              child: Icon(LucideIcons.trash2, color: c.tag(TagColor.red).foreground),
            ),
            onDismissed: (_) => onDelete(e),
            child: InkWell(
              onTap: () => onEdit(e),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.food.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body.copyWith(color: c.text),
                          ),
                          Text(
                            '${formatServings(e.log.servings)} x ${e.food.servingLabel}',
                            style: AppText.small.copyWith(color: c.muted),
                          ),
                        ],
                      ),
                    ),
                    Text(whole(e.kcal), style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Save as a meal'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Meal name'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, _controller.text), child: const Text('Save')),
      ],
    );
  }
}
