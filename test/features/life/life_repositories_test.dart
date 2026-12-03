import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/core/db/app_database.dart';
import 'package:habit_tracker/core/db/tables/life.dart';
import 'package:habit_tracker/features/finance/data/finance_repository.dart';
import 'package:habit_tracker/features/finance/domain/finance_logic.dart';
import 'package:habit_tracker/features/goals/data/goal_repository.dart';
import 'package:habit_tracker/features/reading/data/reading_repository.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  group('goals', () {
    test('progress follows ticked milestones', () async {
      final repo = GoalRepository(db);
      await repo.create(title: 'Run a 10k', milestones: ['5k', '7k', '10k']);
      var goal = (await repo.watchGoals().first).single;
      expect(goal.milestones.map((m) => m.title), ['5k', '7k', '10k']);
      expect(goal.progress, 0);

      await repo.setMilestoneDone(goal.milestones.first.id, true);
      goal = (await repo.watchGoals().first).single;
      expect(goal.doneCount, 1);
      expect(goal.progress, closeTo(1 / 3, 0.001));
    });

    test('marking achieved completes it, and milestones can be added and removed', () async {
      final repo = GoalRepository(db);
      final g = await repo.create(title: 'Read more', targetDay: '2026-12-31');
      await repo.addMilestone(g.id, 'Finish one book');
      await repo.addMilestone(g.id, 'Finish two books');
      var goal = (await repo.watchGoals().first).single;
      expect(goal.milestones, hasLength(2));

      await repo.deleteMilestone(goal.milestones.first.id);
      goal = (await repo.watchGoals().first).single;
      expect(goal.milestones.single.title, 'Finish two books');

      await repo.setAchieved(g.id, true);
      expect((await repo.watchGoals().first).single.progress, 1);
      await repo.setAchieved(g.id, false);
      expect((await repo.watchGoals().first).single.progress, 0);

      await repo.delete(g.id);
      expect(await repo.watchGoals().first, isEmpty);
    });
  });

  group('finance', () {
    test('summary totals income, expenses and ranks categories', () async {
      final repo = FinanceRepository(db);
      await repo.add(day: '2026-12-01', amount: 3000, isIncome: true, category: 'Salary');
      await repo.add(day: '2026-12-02', amount: 40, category: 'Food');
      await repo.add(day: '2026-12-03', amount: 25.5, category: 'Food');
      await repo.add(day: '2026-12-03', amount: 100, category: 'Bills');
      await repo.add(day: '2027-01-01', amount: 999, category: 'Fun'); // outside the month

      final month = await repo.watchRange('2026-12-01', '2026-12-31').first;
      expect(month, hasLength(4));
      final s = summarize(month);
      expect(s.income, 3000);
      expect(s.expense, 165.5);
      expect(s.net, 2834.5);
      expect(s.byCategory.map((e) => e.key), ['Bills', 'Food']);
      expect(s.byCategory.last.value, 65.5);
    });

    test('edit and delete a transaction', () async {
      final repo = FinanceRepository(db);
      await repo.add(day: '2026-12-02', amount: 10, category: 'Food');
      final t = (await repo.watchRange('2026-12-01', '2026-12-31').first).single;
      await repo.update(t.id, day: '2026-12-02', amount: 12, isIncome: false, category: 'Fun', note: 'cinema');
      final updated = (await repo.watchRange('2026-12-01', '2026-12-31').first).single;
      expect(updated.amount, 12);
      expect(updated.category, 'Fun');
      await repo.delete(t.id);
      expect(await repo.watchRange('2026-12-01', '2026-12-31').first, isEmpty);
    });

    test('money formatting', () {
      expect(formatMoney(1234.5), '1,234.50');
      expect(formatMoney(40), '40');
      expect(formatMoney(1000000), '1,000,000');
      expect(formatMoney(-25.25), '-25.25');
    });
  });

  group('reading', () {
    test('finishing a book fills its pages and finish day', () async {
      final repo = ReadingRepository(db);
      await repo.saveBook(title: 'Dune', author: 'Herbert', totalPages: 600, pagesRead: 120, status: ReadStatus.reading);
      var book = (await repo.watchBooks().first).single;
      expect(book.pagesRead, 120);
      expect(book.finishedDay, isNull);

      await repo.saveBook(
        id: book.id, title: 'Dune', author: 'Herbert', totalPages: 600, pagesRead: 120,
        status: ReadStatus.finished, rating: 5, today: '2026-12-02',
      );
      book = (await repo.watchBooks().first).single;
      expect(book.pagesRead, 600);
      expect(book.finishedDay, '2026-12-02');
      expect(book.rating, 5);

      await repo.deleteBook(book.id);
      expect(await repo.watchBooks().first, isEmpty);
    });

    test('watchlist items keep season and episode', () async {
      final repo = ReadingRepository(db);
      await repo.saveWatchItem(
        title: 'Severance', kind: WatchKind.series, status: WatchStatus.watching,
        season: 2, episode: 4, platform: 'Apple TV',
      );
      var item = (await repo.watchWatchlist().first).single;
      expect(item.season, 2);
      expect(item.kind, WatchKind.series);

      await repo.saveWatchItem(
        id: item.id, title: 'Severance', kind: WatchKind.series, status: WatchStatus.watched,
        season: 2, episode: 10, rating: 5,
      );
      item = (await repo.watchWatchlist().first).single;
      expect(item.status, WatchStatus.watched);
      expect(item.episode, 10);

      await repo.deleteWatchItem(item.id);
      expect(await repo.watchWatchlist().first, isEmpty);
    });
  });
}
