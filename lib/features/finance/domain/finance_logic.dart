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
