import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../mood/domain/mood_logic.dart';
import '../../mood/providers.dart';
import '../../mood/ui/mood_picker.dart';

/// One-tap mood for today. Keeps whatever else was logged for the day.
class MoodCard extends ConsumerWidget {
  const MoodCard({super.key, required this.day});

  final String day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final log = ref.watch(moodForDayProvider(day)).value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('How are you feeling?', style: AppText.bodyMedium.copyWith(color: c.text)),
          const SizedBox(height: 6),
          MoodPicker(
            value: log?.mood ?? 0,
            size: 24,
            onChanged: (v) => ref.read(moodRepositoryProvider).save(
                  day: day,
                  mood: v,
                  energy: log?.energy ?? 0,
                  tags: splitTags(log?.tags ?? ''),
                  journal: log?.journal ?? '',
                  gratitude: log?.gratitude ?? '',
                ),
          ),
        ]),
      ),
    );
  }
}
