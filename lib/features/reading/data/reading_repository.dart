import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/common.dart';
import '../../../core/db/tables/life.dart';

class ReadingRepository {
  ReadingRepository(this._db);

  final AppDatabase _db;

  // ---- books ----

  Stream<List<Book>> watchBooks() {
    final q = _db.select(_db.books)
      ..where((b) => b.deletedAt.isNull())
      ..orderBy([(b) => OrderingTerm.desc(b.updatedAt)]);
    return q.watch();
  }

  Future<void> saveBook({
    String? id,
    required String title,
    String author = '',
    int totalPages = 0,
    int pagesRead = 0,
    ReadStatus status = ReadStatus.toRead,
    int rating = 0,
    String note = '',
    String? today,
  }) {
    // Finishing a book fills in its pages and the day it was finished.
    final finished = status == ReadStatus.finished;
    final pages = finished && totalPages > 0 ? totalPages : pagesRead;
    final finishedDay = finished ? today : null;
    if (id == null) {
      return _db.into(_db.books).insert(
            BooksCompanion.insert(
              title: title,
              author: Value(author),
              totalPages: Value(totalPages),
              pagesRead: Value(pages),
              status: Value(status),
              rating: Value(rating),
              note: Value(note),
              finishedDay: Value(finishedDay),
            ),
          );
    }
    return (_db.update(_db.books)..where((b) => b.id.equals(id))).write(
      BooksCompanion(
        title: Value(title),
        author: Value(author),
        totalPages: Value(totalPages),
        pagesRead: Value(pages),
        status: Value(status),
        rating: Value(rating),
        note: Value(note),
        // Keep the original finish day when editing an already finished book.
        finishedDay: finished && today == null ? const Value.absent() : Value(finishedDay),
        updatedAt: Value(utcNow()),
      ),
    );
  }

  Future<void> deleteBook(String id) {
    return (_db.update(_db.books)..where((b) => b.id.equals(id)))
        .write(BooksCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }

  // ---- watchlist ----

  Stream<List<WatchItem>> watchWatchlist() {
    final q = _db.select(_db.watchItems)
      ..where((w) => w.deletedAt.isNull())
      ..orderBy([(w) => OrderingTerm.desc(w.updatedAt)]);
    return q.watch();
  }

  Future<void> saveWatchItem({
    String? id,
    required String title,
    WatchKind kind = WatchKind.movie,
    WatchStatus status = WatchStatus.want,
    int season = 0,
    int episode = 0,
    int rating = 0,
    String platform = '',
    String note = '',
  }) {
    if (id == null) {
      return _db.into(_db.watchItems).insert(
            WatchItemsCompanion.insert(
              title: title,
              kind: Value(kind),
              status: Value(status),
              season: Value(season),
              episode: Value(episode),
              rating: Value(rating),
              platform: Value(platform),
              note: Value(note),
            ),
          );
    }
    return (_db.update(_db.watchItems)..where((w) => w.id.equals(id))).write(
      WatchItemsCompanion(
        title: Value(title),
        kind: Value(kind),
        status: Value(status),
        season: Value(season),
        episode: Value(episode),
        rating: Value(rating),
        platform: Value(platform),
        note: Value(note),
        updatedAt: Value(utcNow()),
      ),
    );
  }

  Future<void> deleteWatchItem(String id) {
    return (_db.update(_db.watchItems)..where((w) => w.id.equals(id)))
        .write(WatchItemsCompanion(deletedAt: Value(utcNow()), updatedAt: Value(utcNow())));
  }
}
