import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import '../../core/settings/providers.dart';
import 'data/finance_repository.dart';
import 'domain/finance_logic.dart';

final financeRepositoryProvider =
    Provider<FinanceRepository>((ref) => FinanceRepository(ref.watch(appDatabaseProvider)));

/// Transactions for a month, keyed by the first day of the month as yyyy-MM-dd.
final monthTransactionsProvider = StreamProvider.family<List<Transaction>, String>((ref, monthStart) {
  final first = DateTime.parse(monthStart);
  final last = DateTime(first.year, first.month + 1, 0);
  String key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  return ref.watch(financeRepositoryProvider).watchRange(key(first), key(last));
});

/// Monthly budgets by expense category.
final budgetsProvider = Provider<Map<String, double>>(
  (ref) => budgetsFrom(ref.watch(settingsProvider).value ?? const {}),
);
