import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../body/domain/body_logic.dart';
import '../providers.dart';

/// Create a custom food, or edit [existing]. Returns the saved food's id, or null if cancelled.
Future<String?> showFoodForm(BuildContext context, {Food? existing, String? name}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => FoodFormSheet(existing: existing, initialName: name),
  );
}

class FoodFormSheet extends ConsumerStatefulWidget {
  const FoodFormSheet({super.key, this.existing, this.initialName});

  final Food? existing;
  final String? initialName;

  @override
  ConsumerState<FoodFormSheet> createState() => _FoodFormSheetState();
}

class _FoodFormSheetState extends ConsumerState<FoodFormSheet> {
  late final _name = TextEditingController(text: widget.existing?.name ?? widget.initialName ?? '');
  late final _brand = TextEditingController(text: widget.existing?.brand ?? '');
  late final _serving = TextEditingController(text: widget.existing?.servingLabel ?? '1 serving');
  late final _kcal = _num(widget.existing?.kcal);
  late final _protein = _num(widget.existing?.protein);
  late final _carbs = _num(widget.existing?.carbs);
  late final _fat = _num(widget.existing?.fat);
  bool _nameError = false;

  TextEditingController _num(double? v) =>
      TextEditingController(text: v == null || v == 0 ? '' : formatNumber(v));

  @override
  void dispose() {
    for (final c in [_name, _brand, _serving, _kcal, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    final repo = ref.read(foodRepositoryProvider);
    final serving = _serving.text.trim().isEmpty ? '1 serving' : _serving.text.trim();
    final kcal = parseNumber(_kcal.text) ?? 0;
    final protein = parseNumber(_protein.text) ?? 0;
    final carbs = parseNumber(_carbs.text) ?? 0;
    final fat = parseNumber(_fat.text) ?? 0;
    final e = widget.existing;
    String id;
    if (e == null) {
      final food = await repo.createFood(
        name: name, brand: _brand.text.trim(), servingLabel: serving,
        kcal: kcal, protein: protein, carbs: carbs, fat: fat,
      );
      id = food.id;
    } else {
      await repo.updateFood(
        e.id,
        name: name, brand: _brand.text.trim(), servingLabel: serving,
        kcal: kcal, protein: protein, carbs: carbs, fat: fat,
      );
      id = e.id;
    }
    if (mounted) Navigator.pop(context, id);
  }

  Future<void> _delete() async {
    await ref.read(foodRepositoryProvider).deleteFood(widget.existing!.id);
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
              Text(widget.existing == null ? 'New food' : 'Edit food', style: AppText.h2.copyWith(color: c.text)),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                autofocus: widget.existing == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Name',
                  errorText: _nameError ? 'Give it a name' : null,
                ),
                onChanged: (_) {
                  if (_nameError) setState(() => _nameError = false);
                },
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _brand,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Brand (optional)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _serving,
                    decoration: const InputDecoration(labelText: 'Serving size'),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Text('PER SERVING', style: AppText.label.copyWith(color: c.muted)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _input('Calories', _kcal, 'kcal')),
                const SizedBox(width: 12),
                Expanded(child: _input('Protein', _protein, 'g')),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _input('Carbs', _carbs, 'g')),
                const SizedBox(width: 12),
                Expanded(child: _input('Fat', _fat, 'g')),
              ]),
              const SizedBox(height: 20),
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
