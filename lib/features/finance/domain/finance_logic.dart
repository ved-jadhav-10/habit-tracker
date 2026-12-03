import '../../../core/db/app_database.dart';

const expenseCategories = [
  'Food',
  'Transport',
  'Home',
  'Health',
  'Fun',
  'Shopping',
  'Bills',
  'Other',
];

const incomeCategories = ['Salary', 'Gift', 'Other'];

class FinanceSummary {
  const FinanceSummary({required this.income, required this.expense, required this.byCategory});

  final double income;
  final double expense;

  /// Expense totals per category, biggest first.
  final List<MapEntry<String, double>> byCategory;

  double get net => income - expense;
}

FinanceSummary summarize(List<Transaction> transactions) {
  var income = 0.0, expense = 0.0;
  final cats = <String, double>{};
  for (final t in transactions) {
    if (t.isIncome) {
      income += t.amount;
    } else {
      expense += t.amount;
      cats[t.category] = (cats[t.category] ?? 0) + t.amount;
    }
  }
  final sorted = cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return FinanceSummary(income: income, expense: expense, byCategory: sorted);
}

/// "1,234.50" with thousands separators, dropping ".00" for whole amounts.
String formatMoney(double v) {
  final negative = v < 0;
  final fixed = v.abs().toStringAsFixed(2);
  final parts = fixed.split('.');
  final whole = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
    buf.write(whole[i]);
  }
  final cents = parts[1] == '00' ? '' : '.${parts[1]}';
  return '${negative ? '-' : ''}$buf$cents';
}

/// Settings key holding the monthly budget for [category].
String budgetKey(String category) => 'budget_$category';

/// Monthly budgets by category, from settings. Categories without one are left out.
Map<String, double> budgetsFrom(Map<String, String> settings) => {
      for (final c in expenseCategories)
        if ((double.tryParse(settings[budgetKey(c)] ?? '') ?? 0) > 0) c: double.parse(settings[budgetKey(c)]!),
    };

/// One category's spending against its budget, if it has one.
class BudgetLine {
  const BudgetLine(this.category, this.spent, this.budget);

  final String category;
  final double spent;
  final double? budget;

  bool get over => budget != null && spent > budget!;

  /// Share of the budget used, or null without a budget.
  double? get used => budget == null ? null : spent / budget!;
}

/// Spending per category plus budgeted categories with nothing spent yet, biggest spend first.
List<BudgetLine> budgetLines(FinanceSummary summary, Map<String, double> budgets) {
  final spent = Map.fromEntries(summary.byCategory);
  final cats = {...spent.keys, ...budgets.keys};
  final lines = [for (final c in cats) BudgetLine(c, spent[c] ?? 0, budgets[c])];
  lines.sort((a, b) {
    final bySpend = b.spent.compareTo(a.spent);
    return bySpend != 0 ? bySpend : a.category.compareTo(b.category);
  });
  return lines;
}
