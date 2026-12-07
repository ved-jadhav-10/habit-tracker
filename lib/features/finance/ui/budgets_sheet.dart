import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/providers.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../domain/finance_logic.dart';
import '../providers.dart';

/// Set a monthly budget per spending category. Empty means no budget.
Future<void> showBudgetsSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _BudgetsSheet(),
    );

class _BudgetsSheet extends ConsumerStatefulWidget {
  const _BudgetsSheet();

  @override
  ConsumerState<_BudgetsSheet> createState() => _BudgetsSheetState();
}

class _BudgetsSheetState extends ConsumerState<_BudgetsSheet> {
  late final Map<String, TextEditingController> _fields = {
    for (final c in expenseCategories)
      c: TextEditingController(text: _initial(ref.read(budgetsProvider)[c])),
  };

  static String _initial(double? v) => v == null ? '' : formatMoney(v).replaceAll(',', '');

  @override
  void dispose() {
    for (final f in _fields.values) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final settings = ref.read(settingsRepositoryProvider);
    for (final e in _fields.entries) {
      final v = double.tryParse(e.value.text.trim().replaceAll(',', ''));
      if (v == null || v <= 0) {
        await settings.remove(budgetKey(e.key));
      } else {
        await settings.set(budgetKey(e.key), '$v');
      }
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('Monthly budgets', style: AppText.h2.copyWith(color: c.text)),
            const SizedBox(height: 4),
            Text('Leave a category empty for no budget.', style: AppText.small.copyWith(color: c.muted)),
            const SizedBox(height: 12),
            for (final e in _fields.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Expanded(child: Text(e.key, style: AppText.body.copyWith(color: c.text))),
                  SizedBox(
                    width: 120,
                    child: Semantics(
                      label: '${e.key} budget',
                      child: TextField(
                        controller: e.value,
                        textAlign: TextAlign.end,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: AppText.mono.copyWith(color: c.text),
                        decoration: const InputDecoration(hintText: 'No budget', isDense: true),
                      ),
                    ),
                  ),
                ]),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.text,
                  foregroundColor: c.background,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                onPressed: _save,
                child: const Text('Save'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
