import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/icon_picker.dart';
import '../../../core/widgets/tag_color_picker.dart';
import '../providers.dart';

/// Create a goal, or edit [existing].
Future<void> showGoalForm(BuildContext context, {Goal? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => GoalFormSheet(existing: existing),
  );
}

class GoalFormSheet extends ConsumerStatefulWidget {
  const GoalFormSheet({super.key, this.existing});

  final Goal? existing;

  @override
  ConsumerState<GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends ConsumerState<GoalFormSheet> {
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late String _icon = widget.existing?.icon ?? 'target';
  late int _color = widget.existing?.color ?? 4;
  late DateTime? _target = widget.existing?.targetDay == null ? null : parseDay(widget.existing!.targetDay!);
  bool _titleError = false;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _target ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _target = picked);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    final repo = ref.read(goalRepositoryProvider);
    final target = _target == null ? null : dayKey(_target!);
    final e = widget.existing;
    if (e == null) {
      await repo.create(title: title, icon: _icon, color: _color, targetDay: target, note: _note.text.trim());
    } else {
      await repo.update(e.id, title: title, icon: _icon, color: _color, targetDay: target, note: _note.text.trim());
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(goalRepositoryProvider).delete(widget.existing!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
                      hintText: 'Goal, e.g. Run a 10k',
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
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(LucideIcons.calendar, size: 16),
                    label: Text(_target == null ? 'Target date' : DateFormat('d MMM yyyy').format(_target!)),
                  ),
                ),
                if (_target != null)
                  IconButton(
                    tooltip: 'Clear target date',
                    icon: Icon(LucideIcons.x, size: 16, color: c.muted),
                    onPressed: () => setState(() => _target = null),
                  ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Why does this matter?'),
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
