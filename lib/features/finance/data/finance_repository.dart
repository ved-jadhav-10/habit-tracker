import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';

class FinanceRepository {
  FinanceRepository(this._db);

  final AppDatabase _db;

  /// Transactions from [from] to [to] (day keys), newest first.
  Stream<List<Transaction>> watchRange(String from, String to) {
    final q = _db.select(_db.transactions)
      ..where((t) => t.day.isBiggerOrEqualValue(from) & t.day.isSmallerOrEqualValue(to) & t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.day), (t) => OrderingTerm.desc(t.createdAt)]);
    return q.watch();
  }

  Future<void> add({
    required String day,
    required double amount,
    bool isIncome = false,
    String category = 'Other',
    String note = '',
  }) {
    return _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            day: day,
            amount: amount,
            isIncome: Value(isIncome),
            category: Value(category),
            note: Value(note),
          ),
        );
  }

  Future<void> update(
    String id, {
    required String day,
    required double amount,
    required bool isIncome,
    required String category,
    String note = '',
  }) {
    return (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        day: Value(day),
        amount: Value(amount),
        isIncome: Value(isIncome),
        category: Value(category),
        note: Value(note),
        updatedAt: Value(utcNow()),
      ),
    );
  }

  Future<void> delete(String id) {
    return (_db.update(_db.transactions)..where((t) => t.id.equals(id)))
        .write(TransactionsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }
}
