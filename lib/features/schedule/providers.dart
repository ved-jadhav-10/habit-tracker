import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/providers.dart';
import 'data/event_repository.dart';

final eventRepositoryProvider =
    Provider<EventRepository>((ref) => EventRepository(ref.watch(appDatabaseProvider)));

final allEventsProvider = StreamProvider<List<Event>>(
  (ref) => ref.watch(eventRepositoryProvider).watchAll(),
);
