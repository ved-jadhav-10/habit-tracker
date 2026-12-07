import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../domain/mood_logic.dart';
import '../providers.dart';
import 'mood_form_sheet.dart';
import 'mood_picker.dart';

class MoodScreen extends ConsumerWidget {
  const MoodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final logs = ref.watch(recentMoodProvider).value ?? const <MoodLog>[];
    final from = dayKey(today.subtract(const Duration(days: 6)));
    final stats = computeMoodStats(logs.where((l) => l.day.compareTo(from) >= 0).toList());
    final todayLog = logs.where((l) => l.day == dayKey(today)).firstOrNull;

    return SubPageScaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showMoodForm(context, day: today, existing: todayLog),
        icon: const Icon(LucideIcons.pencil),
        label: Text(todayLog == null ? 'How was today?' : 'Edit today'),
      ),
      children: [
        const PageHeader(title: 'Mood & Journal', icon: LucideIcons.smile, subtitle: 'How the days feel'),
        if (logs.isEmpty)
          const EmptyState(
            icon: LucideIcons.smile,
            message: 'Nothing logged yet.\nTap the button to record today.',
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Expanded(
                child: StatTile(
                  value: stats.averageMood == 0 ? '-' : stats.averageMood.toStringAsFixed(1),
                  label: 'Avg mood',
                ),
              ),
              Expanded(
                child: StatTile(
                  value: stats.averageEnergy == 0 ? '-' : stats.averageEnergy.toStringAsFixed(1),
                  label: 'Avg energy',
                ),
              ),
              Expanded(child: StatTile(value: '${stats.entries}', label: 'Last 7 days')),
            ]),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Entries', style: AppText.h3.copyWith(color: c.text)),
          ),
          const SizedBox(height: 6),
          for (final log in logs.take(30))
            _EntryRow(
              log: log,
              onTap: () => showMoodForm(context, day: parseDay(log.day), existing: log),
            ),
        ],
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.log, required this.onTap});
  final MoodLog log;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = log.journal.isNotEmpty ? log.journal : log.gratitude;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(log.mood == 0 ? LucideIcons.minus : moodIcons[log.mood - 1],
              semanticLabel: log.mood == 0 ? 'No mood' : moodLabels[log.mood - 1], size: 22, color: c.text),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(DateFormat('EEE, d MMM').format(parseDay(log.day)),
                  style: AppText.bodyMedium.copyWith(color: c.text)),
              if (text.isNotEmpty)
                Text(text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.small.copyWith(color: c.muted)),
              if (log.tags.isNotEmpty)
                Text(splitTags(log.tags).join(' · '), style: AppText.small.copyWith(color: c.muted)),
            ]),
          ),
          if (log.energy > 0)
            Text('E${log.energy}',
                semanticsLabel: 'Energy ${log.energy}', style: AppText.mono.copyWith(color: c.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}
