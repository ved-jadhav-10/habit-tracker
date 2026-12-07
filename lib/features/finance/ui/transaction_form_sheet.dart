import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../body/domain/body_logic.dart';
import '../domain/finance_logic.dart';
import '../providers.dart';

/// Add a transaction on [day], or edit [existing].
Future<void> showTransactionForm(BuildContext context, {required DateTime day, Transaction? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => TransactionFormSheet(day: day, existing: existing),
  );
}

class TransactionFormSheet extends ConsumerStatefulWidget {
  const TransactionFormSheet({super.key, required this.day, this.existing});

  final DateTime day;
  final Transaction? existing;

  @override
  ConsumerState<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<TransactionFormSheet> {
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : formatNumber(widget.existing!.amount),
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late bool _income = widget.existing?.isIncome ?? false;
  late String _category = widget.existing?.category ?? 'Food';
  late DateTime _date = widget.existing == null ? dateOnly(widget.day) : parseDay(widget.existing!.day);
  bool _amountError = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  List<String> get _categories => _income ? incomeCategories : expenseCategories;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final amount = parseNumber(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _amountError = true);
      return;
    }
    final repo = ref.read(financeRepositoryProvider);
    final e = widget.existing;
    if (e == null) {
      await repo.add(
        day: dayKey(_date), amount: amount, isIncome: _income, category: _category, note: _note.text.trim(),
      );
    } else {
      await repo.update(
        e.id,
        day: dayKey(_date), amount: amount, isIncome: _income, category: _category, note: _note.text.trim(),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(financeRepositoryProvider).delete(widget.existing!.id);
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ChoiceChips<bool>(
                options: const [false, true],
                selected: {_income},
                labelOf: (i) => i ? 'Income' : 'Expense',
                onTap: (i) => setState(() {
                  _income = i;
                  _category = _categories.first;
                }),
              ),
              const SizedBox(height: 16),
              Semantics(
                label: 'Amount',
                child: TextField(
                  controller: _amount,
                  autofocus: widget.existing == null,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: AppText.monoLarge.copyWith(color: c.text),
                  decoration: InputDecoration(
                    hintText: '0',
                    errorText: _amountError ? 'Enter an amount' : null,
                  ),
                  onChanged: (_) {
                    if (_amountError) setState(() => _amountError = false);
                  },
                ),
              ),
              const SizedBox(height: 16),
              ChoiceChips<String>(
                options: _categories,
                selected: {_category},
                labelOf: (cat) => cat,
                onTap: (cat) => setState(() => _category = cat),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(LucideIcons.calendar, size: 16),
                label: Text(DateFormat('EEE, d MMM yyyy').format(_date)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Note'),
              ),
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
