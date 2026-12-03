import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/choice_chips.dart';
import '../domain/mood_logic.dart';
import '../providers.dart';
import 'mood_picker.dart';

const moodTags = ['work', 'family', 'friends', 'social', 'sick', 'tired', 'outdoors', 'stressed'];

/// Log or edit how [day] felt. Pass the existing entry to edit it.
Future<void> showMoodForm(BuildContext context, {required DateTime day, MoodLog? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => MoodFormSheet(day: day, existing: existing),
  );
}

class MoodFormSheet extends ConsumerStatefulWidget {
  const MoodFormSheet({super.key, required this.day, this.existing});

  final DateTime day;
  final MoodLog? existing;

  @override
  ConsumerState<MoodFormSheet> createState() => _MoodFormSheetState();
}

class _MoodFormSheetState extends ConsumerState<MoodFormSheet> {
  late int _mood = widget.existing?.mood ?? 0;
  late int _energy = widget.existing?.energy ?? 0;
  late final Set<String> _tags = {...splitTags(widget.existing?.tags ?? '')};
  late final _gratitude = TextEditingController(text: widget.existing?.gratitude ?? '');
  late final _journal = TextEditingController(text: widget.existing?.journal ?? '');

  @override
  void dispose() {
    _gratitude.dispose();
    _journal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref.read(moodRepositoryProvider).save(
          day: dayKey(widget.day),
          mood: _mood,
          energy: _energy,
          tags: _tags.toList()..sort(),
          gratitude: _gratitude.text.trim(),
          journal: _journal.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(moodRepositoryProvider).delete(dayKey(widget.day));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = AppText.label.copyWith(color: c.muted);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(DateFormat('EEEE, d MMM').format(widget.day), style: AppText.h2.copyWith(color: c.text)),
              const SizedBox(height: 16),
              Text('MOOD', style: label),
              const SizedBox(height: 8),
              MoodPicker(value: _mood, onChanged: (v) => setState(() => _mood = v)),
              const SizedBox(height: 16),
              Text('ENERGY', style: label),
              const SizedBox(height: 8),
              ChoiceChips<int>(
                options: const [1, 2, 3, 4, 5],
                selected: {_energy},
                labelOf: (e) => 'E$e',
                onTap: (e) => setState(() => _energy = _energy == e ? 0 : e),
              ),
              const SizedBox(height: 16),
              Text('TAGS', style: label),
              const SizedBox(height: 8),
              ChoiceChips<String>(
                options: moodTags,
                selected: _tags,
                labelOf: (t) => t,
                onTap: (t) => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _gratitude,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: '3 good things today'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _journal,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Write about your day'),
              ),
              const SizedBox(height: 20),
              Row(children: [
                if (widget.existing != null)
                  TextButton.icon(
                    onPressed: _delete,
                    icon: Icon(LucideIcons.trash2, size: 16, color: c.tag(TagColor.red).foreground),
                    label: Text('Delete',
                        style: AppText.bodyMedium.copyWith(color: c.tag(TagColor.red).foreground)),
                  ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.text,
                    foregroundColor: c.background,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: _save,
                  child: const Text('Save'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
