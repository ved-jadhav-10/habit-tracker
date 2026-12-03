import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/providers.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../body/domain/body_logic.dart';
import '../domain/nutrition.dart';
import '../providers.dart';

/// Edit the daily calorie and macro targets.
Future<void> showGoalsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _GoalsSheet(),
  );
}

class _GoalsSheet extends ConsumerStatefulWidget {
  const _GoalsSheet();

  @override
  ConsumerState<_GoalsSheet> createState() => _GoalsSheetState();
}

class _GoalsSheetState extends ConsumerState<_GoalsSheet> {
  late final FoodGoals _goals = ref.read(foodGoalsProvider);
  late final _kcal = TextEditingController(text: formatNumber(_goals.kcal));
  late final _protein = TextEditingController(text: formatNumber(_goals.protein));
  late final _carbs = TextEditingController(text: formatNumber(_goals.carbs));
  late final _fat = TextEditingController(text: formatNumber(_goals.fat));

  @override
  void dispose() {
    for (final c in [_kcal, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repo = ref.read(settingsRepositoryProvider);
    final entries = {
      'goal_kcal': _kcal,
      'goal_protein': _protein,
      'goal_carbs': _carbs,
      'goal_fat': _fat,
    };
    for (final e in entries.entries) {
      final v = parseNumber(e.value.text);
      if (v != null) await repo.set(e.key, formatNumber(v));
    }
    if (mounted) Navigator.pop(context);
  }

  Widget _input(String label, TextEditingController controller, String unit) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, suffixText: unit),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Daily goals', style: AppText.h2.copyWith(color: c.text)),
              const SizedBox(height: 16),
              _input('Calories', _kcal, 'kcal'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _input('Protein', _protein, 'g')),
                const SizedBox(width: 12),
                Expanded(child: _input('Carbs', _carbs, 'g')),
                const SizedBox(width: 12),
                Expanded(child: _input('Fat', _fat, 'g')),
              ]),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.text,
                    foregroundColor: c.background,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: _save,
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
