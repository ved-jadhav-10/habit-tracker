import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/choice_chips.dart';
import '../domain/sleep_logic.dart';
import '../providers.dart';

const sleepTags = ['caffeine', 'screens', 'alcohol', 'stress', 'late meal', 'exercise'];

/// Log or edit the night that ended on [day]. Pass the existing log to edit it.
Future<void> showSleepForm(BuildContext context, {required DateTime day, SleepLog? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SleepFormSheet(day: day, existing: existing),
  );
}

class SleepFormSheet extends ConsumerStatefulWidget {
  const SleepFormSheet({super.key, required this.day, this.existing});

  /// The morning you woke up.
  final DateTime day;
  final SleepLog? existing;

  @override
  ConsumerState<SleepFormSheet> createState() => _SleepFormSheetState();
}

class _SleepFormSheetState extends ConsumerState<SleepFormSheet> {
  late TimeOfDay _bed;
  late TimeOfDay _wake;
  late int _quality = widget.existing?.quality ?? 0;
  late final Set<String> _tags = {
    ...?widget.existing?.tags.split(',').where((t) => t.isNotEmpty),
  };
  late final _note = TextEditingController(text: widget.existing?.note ?? '');

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _bed = e == null
        ? const TimeOfDay(hour: 23, minute: 0)
        : TimeOfDay.fromDateTime(e.bedtime.toLocal());
    _wake = e == null
        ? const TimeOfDay(hour: 7, minute: 0)
        : TimeOfDay.fromDateTime(e.wakeTime.toLocal());
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Wake time is on [day]; bedtime is the evening before unless it was after midnight.
  (DateTime bed, DateTime wake) get _times {
    final d = dateOnly(widget.day);
    final wake = DateTime(d.year, d.month, d.day, _wake.hour, _wake.minute);
    var bed = DateTime(d.year, d.month, d.day, _bed.hour, _bed.minute);
    if (!bed.isBefore(wake)) bed = bed.subtract(const Duration(days: 1));
    return (bed, wake);
  }

  Future<void> _pick(bool bed) async {
    final picked = await showTimePicker(context: context, initialTime: bed ? _bed : _wake);
    if (picked != null) setState(() => bed ? _bed = picked : _wake = picked);
  }

  Future<void> _save() async {
    final (bed, wake) = _times;
    await ref.read(sleepRepositoryProvider).save(
          day: dayKey(widget.day),
          bedtime: bed,
          wakeTime: wake,
          quality: _quality,
          tags: _tags.toList()..sort(),
          note: _note.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(sleepRepositoryProvider).delete(dayKey(widget.day));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = AppText.label.copyWith(color: c.muted);
    final (bed, wake) = _times;
    final hours = wake.difference(bed).inMinutes / 60;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Night ending ${DateFormat('EEE, d MMM').format(widget.day)}',
                  style: AppText.h2.copyWith(color: c.text)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: _TimeField(label: 'Bedtime', time: _bed, onTap: () => _pick(true))),
                const SizedBox(width: 12),
                Expanded(child: _TimeField(label: 'Woke up', time: _wake, onTap: () => _pick(false))),
              ]),
              const SizedBox(height: 10),
              Text('${formatHours(hours)} of sleep', style: AppText.mono.copyWith(color: c.muted)),
              const SizedBox(height: 16),
              Text('QUALITY', style: label),
              const SizedBox(height: 8),
              ChoiceChips<int>(
                options: const [1, 2, 3, 4, 5],
                selected: {_quality},
                labelOf: (q) => '$q',
                onTap: (q) => setState(() => _quality = _quality == q ? 0 : q),
              ),
              const SizedBox(height: 16),
              Text('WHAT AFFECTED IT', style: label),
              const SizedBox(height: 8),
              ChoiceChips<String>(
                options: sleepTags,
                selected: _tags,
                labelOf: (t) => t,
                onTap: (t) => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Note'),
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

class _TimeField extends StatelessWidget {
  const _TimeField({required this.label, required this.time, required this.onTap});
  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.small.copyWith(color: c.muted)),
            const SizedBox(height: 2),
            Text(time.format(context), style: AppText.monoLarge.copyWith(color: c.text, fontSize: 20)),
          ],
        ),
      ),
    );
  }
}
