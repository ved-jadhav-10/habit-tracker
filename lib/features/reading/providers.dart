import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import 'data/reading_repository.dart';

final readingRepositoryProvider =
    Provider<ReadingRepository>((ref) => ReadingRepository(ref.watch(appDatabaseProvider)));

final booksProvider = StreamProvider<List<Book>>(
  (ref) => ref.watch(readingRepositoryProvider).watchBooks(),
);

final watchlistProvider = StreamProvider<List<WatchItem>>(
  (ref) => ref.watch(readingRepositoryProvider).watchWatchlist(),
);
