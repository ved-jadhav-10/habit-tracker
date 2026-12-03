import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import 'data/body_repository.dart';

final bodyRepositoryProvider =
    Provider<BodyRepository>((ref) => BodyRepository(ref.watch(appDatabaseProvider)));

/// All entries, newest first.
final bodyLogsProvider = StreamProvider<List<BodyLog>>(
  (ref) => ref.watch(bodyRepositoryProvider).watchRange(),
);
