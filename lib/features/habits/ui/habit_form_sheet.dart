import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/habits.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/icon_picker.dart';
import '../../../core/widgets/tag_color_picker.dart';
import '../../schedule/domain/event_logic.dart' show formatMinutes;
import '../domain/habit_templates.dart';
import '../providers.dart';

/// Opens the create form, or the edit form when a habit is given.
Future<void> showHabitForm(BuildContext context, {Habit? habit}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => HabitFormSheet(habit: habit),
  );
}

const _typeLabels = {
  HabitType.check: 'Yes / no',
  HabitType.count: 'Count',
  HabitType.duration: 'Minutes',
  HabitType.avoid: 'Avoid',
};
const _freqLabels = {
  HabitFrequency.daily: 'Every day',
  HabitFrequency.weekdays: 'Chosen days',
  HabitFrequency.perWeek: 'Times a week',
};
const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class HabitFormSheet extends ConsumerStatefulWidget {
  const HabitFormSheet({super.key, this.habit});
  final Habit? habit;

  @override
  ConsumerState<HabitFormSheet> createState() => _HabitFormSheetState();
}

class _HabitFormSheetState extends ConsumerState<HabitFormSheet> {
  late final _name = TextEditingController(text: widget.habit?.name ?? '');
  late final _target = TextEditingController(text: _fmt(widget.habit?.target ?? 1));
  late final _unit = TextEditingController(text: widget.habit?.unit ?? '');
  late String _icon = widget.habit?.icon ?? 'circle-check';
  late int _color = widget.habit?.color ?? 0;
  late HabitType _type = widget.habit?.type ?? HabitType.check;
  late HabitFrequency _freq = widget.habit?.frequency ?? HabitFrequency.daily;
  late int _mask = widget.habit?.weekdayMask ?? 127;
  late int _perWeek = widget.habit?.perWeek ?? 3;
  late int? _reminder = widget.habit?.reminderMinutes;

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _unit.dispose();
    super.dispose();
  }

  bool get _needsTarget => _type == HabitType.count || _type == HabitType.duration;

  void _applyTemplate(HabitTemplate t) {
    setState(() {
      _name.text = t.name;
      _icon = t.icon;
      _color = t.color;
      _type = t.type;
      _target.text = _fmt(t.target);
      _unit.text = t.unit;
    });
  }

  Future<void> _pickReminder() async {
    final current = _reminder ?? 9 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked != null) setState(() => _reminder = picked.hour * 60 + picked.minute);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final target =
        _needsTarget ? (double.tryParse(_target.text) ?? 1).clamp(1, 100000).toDouble() : 1.0;
    final mask = _freq == HabitFrequency.weekdays && _mask == 0 ? 127 : _mask;
    final unit = _type == HabitType.count ? _unit.text.trim() : '';
    final repo = ref.read(habitRepositoryProvider);
    final existing = widget.habit;
    if (existing == null) {
      await repo.create(
        name: name,
        icon: _icon,
        color: _color,
        type: _type,
        target: target,
        unit: unit,
        frequency: _freq,
        weekdayMask: mask,
        perWeek: _perWeek,
        reminderMinutes: _reminder,
      );
    } else {
      await repo.update(
        existing.id,
        HabitsCompanion(
          name: Value(name),
          icon: Value(_icon),
          color: Value(_color),
          type: Value(_type),
          target: Value(target),
          unit: Value(unit),
          frequency: Value(_freq),
          weekdayMask: Value(mask),
          perWeek: Value(_perWeek),
          reminderMinutes: Value(_reminder),
        ),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = AppText.label.copyWith(color: c.muted);
    final tag = c.tag(TagColor.values[_color]);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.habit == null) ...[
                Text('START FROM A TEMPLATE', style: label),
                const SizedBox(height: 8),
                ChoiceChips<HabitTemplate>(
                  options: habitTemplates,
                  selected: const {},
                  labelOf: (t) => t.name,
                  onTap: _applyTemplate,
                ),
                const SizedBox(height: 20),
              ],
              Row(children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () async {
                    final key = await showIconPicker(context, selected: _icon);
                    if (key != null) setState(() => _icon = key);
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: tag.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(iconFor(_icon), color: tag.foreground),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _name,
                    autofocus: widget.habit == null,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppText.h2.copyWith(color: c.text),
                    decoration: const InputDecoration(hintText: 'Habit name'),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Text('COLOUR', style: label),
              const SizedBox(height: 8),
              TagColorPicker(value: _color, onChanged: (v) => setState(() => _color = v)),
              const SizedBox(height: 16),
              Text('TYPE', style: label),
              const SizedBox(height: 8),
              ChoiceChips<HabitType>(
                options: HabitType.values,
                selected: {_type},
                labelOf: (t) => _typeLabels[t]!,
                onTap: (t) => setState(() {
                  _type = t;
                  if (t == HabitType.duration && _target.text == '1') _target.text = '20';
                }),
              ),
              if (_needsTarget) ...[
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _target,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _type == HabitType.duration ? 'Daily minutes' : 'Daily target',
                      ),
                    ),
                  ),
                  if (_type == HabitType.count) ...[
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _unit,
                        decoration: const InputDecoration(labelText: 'Unit (glasses, pages)'),
                      ),
                    ),
                  ],
                ]),
              ],
              const SizedBox(height: 16),
              Text('REPEAT', style: label),
              const SizedBox(height: 8),
              ChoiceChips<HabitFrequency>(
                options: HabitFrequency.values,
                selected: {_freq},
                labelOf: (f) => _freqLabels[f]!,
                onTap: (f) => setState(() => _freq = f),
              ),
              if (_freq == HabitFrequency.weekdays) ...[
                const SizedBox(height: 10),
                ChoiceChips<int>(
                  options: const [0, 1, 2, 3, 4, 5, 6],
                  selected: {
                    for (var i = 0; i < 7; i++)
                      if (_mask & (1 << i) != 0) i,
                  },
                  labelOf: (i) => _dayNames[i],
                  onTap: (i) => setState(() => _mask ^= 1 << i),
                ),
              ],
              if (_freq == HabitFrequency.perWeek) ...[
                const SizedBox(height: 10),
                ChoiceChips<int>(
                  options: const [1, 2, 3, 4, 5, 6, 7],
                  selected: {_perWeek},
                  labelOf: (i) => '${i}x',
                  onTap: (i) => setState(() => _perWeek = i),
                ),
              ],
              const SizedBox(height: 16),
              Text('REMINDER', style: label),
              const SizedBox(height: 8),
              Row(children: [
                OutlinedButton.icon(
                  onPressed: _pickReminder,
                  icon: Icon(_reminder == null ? LucideIcons.bellOff : LucideIcons.bell, size: 16, color: c.text),
                  label: Text(
                    _reminder == null ? 'No reminder' : formatMinutes(_reminder!),
                    style: AppText.bodyMedium.copyWith(color: c.text),
                  ),
                ),
                if (_reminder != null)
                  IconButton(
                    tooltip: 'Remove reminder',
                    icon: Icon(LucideIcons.x, size: 16, color: c.muted),
                    onPressed: () => setState(() => _reminder = null),
                  ),
              ]),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.text,
                    foregroundColor: c.background,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: _save,
                  child: Text(widget.habit == null ? 'Add habit' : 'Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
