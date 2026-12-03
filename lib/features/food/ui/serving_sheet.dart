import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../domain/nutrition.dart';

/// Asks how many servings of [food]. Returns the amount, or null if cancelled.
Future<double?> showServingSheet(
  BuildContext context, {
  required Food food,
  double initial = 1,
  String actionLabel = 'Add',
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ServingSheet(food: food, initial: initial, actionLabel: actionLabel),
  );
}

class _ServingSheet extends StatefulWidget {
  const _ServingSheet({required this.food, required this.initial, required this.actionLabel});

  final Food food;
  final double initial;
  final String actionLabel;

  @override
  State<_ServingSheet> createState() => _ServingSheetState();
}

class _ServingSheetState extends State<_ServingSheet> {
  late double _servings = widget.initial;

  void _change(double delta) => setState(() => _servings = (_servings + delta).clamp(0.5, 99));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final f = widget.food;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.name, style: AppText.h2.copyWith(color: c.text)),
            if (f.brand.isNotEmpty) Text(f.brand, style: AppText.small.copyWith(color: c.muted)),
            const SizedBox(height: 16),
            Row(children: [
              IconButton.outlined(
                tooltip: 'Fewer servings',
                onPressed: () => _change(-0.5),
                icon: const Icon(LucideIcons.minus, size: 18),
              ),
              Expanded(
                child: Column(children: [
                  Text(formatServings(_servings), style: AppText.monoLarge.copyWith(color: c.text)),
                  Text(_servings == 1 ? f.servingLabel : '${f.servingLabel} each',
                      style: AppText.small.copyWith(color: c.muted)),
                ]),
              ),
              IconButton.outlined(
                tooltip: 'More servings',
                onPressed: () => _change(0.5),
                icon: const Icon(LucideIcons.plus, size: 18),
              ),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              _Macro(whole(f.kcal * _servings), 'kcal'),
              _Macro('${whole(f.protein * _servings)} g', 'protein'),
              _Macro('${whole(f.carbs * _servings)} g', 'carbs'),
              _Macro('${whole(f.fat * _servings)} g', 'fat'),
            ]),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.text,
                  foregroundColor: c.background,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                onPressed: () => Navigator.pop(context, _servings),
                child: Text(widget.actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  const _Macro(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: AppText.mono.copyWith(color: c.text)),
        Text(label, style: AppText.small.copyWith(color: c.muted)),
      ]),
    );
  }
}
