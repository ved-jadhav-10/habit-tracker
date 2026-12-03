import '../../../core/db/app_database.dart';

class MoodStats {
  const MoodStats({required this.entries, required this.averageMood, required this.averageEnergy, required this.topTags});

  final int entries;

  /// Mean of the days with a mood set, or 0.
  final double averageMood;
  final double averageEnergy;

  /// Most used tags, most common first.
  final List<String> topTags;

  static const empty = MoodStats(entries: 0, averageMood: 0, averageEnergy: 0, topTags: []);
}

List<String> splitTags(String tags) => tags.split(',').where((t) => t.isNotEmpty).toList();

MoodStats computeMoodStats(List<MoodLog> logs) {
  if (logs.isEmpty) return MoodStats.empty;
  double mean(Iterable<int> v) {
    final set = v.where((x) => x > 0).toList();
    return set.isEmpty ? 0 : set.reduce((a, b) => a + b) / set.length;
  }

  final counts = <String, int>{};
  for (final l in logs) {
    for (final t in splitTags(l.tags)) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
  }
  final top = counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));

  return MoodStats(
    entries: logs.length,
    averageMood: mean(logs.map((l) => l.mood)),
    averageEnergy: mean(logs.map((l) => l.energy)),
    topTags: top.take(3).toList(),
  );
}
