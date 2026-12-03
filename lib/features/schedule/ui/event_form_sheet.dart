import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/events.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/icon_picker.dart';
import '../../../core/widgets/tag_color_picker.dart';
import '../providers.dart';

const _repeatLabels = {
  EventRepeat.none: 'Does not repeat',
  EventRepeat.daily: 'Daily',
  EventRepeat.weekdays: 'Weekdays',
  EventRepeat.weekly: 'Weekly',
  EventRepeat.monthly: 'Monthly',
};

/// Add an event on [day], or edit [existing].
Future<void> showEventForm(BuildContext context, {required DateTime day, Event? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => EventFormSheet(day: day, existing: existing),
  );
}

class EventFormSheet extends ConsumerStatefulWidget {
  const EventFormSheet({super.key, required this.day, this.existing});

  final DateTime day;
  final Event? existing;

  @override
  ConsumerState<EventFormSheet> createState() => _EventFormSheetState();
}

class _EventFormSheetState extends ConsumerState<EventFormSheet> {
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late String _icon = widget.existing?.icon ?? 'calendar';
  late int _color = widget.existing?.color ?? 3;
  late DateTime _date = widget.existing == null ? dateOnly(widget.day) : parseDay(widget.existing!.day);
  late bool _allDay = widget.existing == null ? false : widget.existing!.startMinute == null;
  late TimeOfDay _start = _toTime(widget.existing?.startMinute ?? 9 * 60);
  late TimeOfDay _end = _toTime(widget.existing?.endMinute ?? 10 * 60);
  late EventRepeat _repeat = widget.existing?.repeat ?? EventRepeat.none;
  bool _titleError = false;

  static TimeOfDay _toTime(int minutes) => TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool start) async {
    final picked = await showTimePicker(context: context, initialTime: start ? _start : _end);
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    final repo = ref.read(eventRepositoryProvider);
    final start = _allDay ? null : _minutes(_start);
    // An end before the start is treated as no end time.
    final end = _allDay || _minutes(_end) <= _minutes(_start) ? null : _minutes(_end);
    final e = widget.existing;
    if (e == null) {
      await repo.create(
        title: title, day: dayKey(_date), icon: _icon, color: _color,
        startMinute: start, endMinute: end, repeat: _repeat, notes: _notes.text.trim(),
      );
    } else {
      await repo.update(
        e.id,
        title: title, day: dayKey(_date), icon: _icon, color: _color,
        startMinute: start, endMinute: end, repeat: _repeat, notes: _notes.text.trim(),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(eventRepositoryProvider).delete(widget.existing!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tag = c.tag(TagColor.values[_color]);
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
              Row(children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () async {
                    final key = await showIconPicker(context, selected: _icon);
                    if (key != null) setState(() => _icon = key);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: tag.background, borderRadius: BorderRadius.circular(8)),
                    child: Icon(iconFor(_icon), color: tag.foreground),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _title,
                    autofocus: widget.existing == null,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Event title',
                      errorText: _titleError ? 'Give it a title' : null,
                    ),
                    onChanged: (_) {
                      if (_titleError) setState(() => _titleError = false);
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              TagColorPicker(value: _color, onChanged: (v) => setState(() => _color = v)),
              const SizedBox(height: 16),
              Text('WHEN', style: label),
              const SizedBox(height: 8),
              _Field(
                icon: LucideIcons.calendar,
                text: DateFormat('EEE, d MMM yyyy').format(_date),
                onTap: _pickDate,
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: _Field(
                    icon: LucideIcons.clock,
                    text: _allDay ? 'All day' : _start.format(context),
                    onTap: _allDay ? null : () => _pickTime(true),
                  ),
                ),
                if (!_allDay) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Field(
                      icon: LucideIcons.arrowRight,
                      text: _end.format(context),
                      onTap: () => _pickTime(false),
                    ),
                  ),
                ],
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('All day', style: AppText.body.copyWith(color: c.text)),
                value: _allDay,
                onChanged: (v) => setState(() => _allDay = v),
              ),
              Text('REPEAT', style: label),
              const SizedBox(height: 8),
              ChoiceChips<EventRepeat>(
                options: EventRepeat.values,
                selected: {_repeat},
                labelOf: (r) => _repeatLabels[r]!,
                onTap: (r) => setState(() => _repeat = r),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notes,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Notes'),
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

class _Field extends StatelessWidget {
  const _Field({required this.icon, required this.text, this.onTap});
  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(children: [
          Icon(icon, size: 16, color: c.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: AppText.body.copyWith(color: onTap == null ? c.muted : c.text)),
          ),
        ]),
      ),
    );
  }
}
