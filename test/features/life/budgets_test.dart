import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/features/finance/domain/finance_logic.dart';

final _at = DateTime(2026, 11, 1).toUtc();

Transaction _spend(String category, double amount) => Transaction(
      id: '$category$amount', createdAt: _at, updatedAt: _at, day: '2026-12-02', amount: amount,
      isIncome: false, category: category, note: '',
    );

void main() {
  test('budgets come from settings and ignore blanks and zeros', () {
    final budgets = budgetsFrom({'budget_Food': '300', 'budget_Fun': '0', 'budget_Bills': 'x', 'theme_mode': 'dark'});
    expect(budgets, {'Food': 300.0});
  });

  test('lines show spend against budget, including budgeted categories with no spend', () {
    final summary = summarize([_spend('Food', 320), _spend('Fun', 40), _spend('Food', 10)]);
    final lines = budgetLines(summary, {'Food': 300, 'Transport': 100});
    expect(lines.map((l) => l.category), ['Food', 'Fun', 'Transport']);
    final food = lines.first;
    expect(food.spent, 330);
    expect(food.over, isTrue);
    expect(food.used, closeTo(1.1, 0.001));
    expect(lines[1].budget, isNull);
    expect(lines[1].used, isNull);
    expect(lines[2].spent, 0);
    expect(lines[2].over, isFalse);
  });
}
