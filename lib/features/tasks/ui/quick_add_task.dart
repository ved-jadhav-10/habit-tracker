import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../providers.dart';

/// "+ Add a task" row. Type a title and press done to create it.
/// Pass a day key to plan the task for that day, or null for the backlog.
class QuickAddTask extends ConsumerStatefulWidget {
  const QuickAddTask({super.key, this.day, this.hint = 'Add a task'});

  final String? day;
  final String hint;

  @override
  ConsumerState<QuickAddTask> createState() => _QuickAddTaskState();
}

class _QuickAddTaskState extends ConsumerState<QuickAddTask> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit(String text) async {
    final title = text.trim();
    if (title.isEmpty) return;
    _controller.clear();
    await ref.read(taskRepositoryProvider).create(title: title, day: widget.day);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Row(
        children: [
          Icon(LucideIcons.plus, size: 16, color: c.muted),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _controller,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              style: AppText.body.copyWith(color: c.text),
              decoration: InputDecoration(hintText: widget.hint),
              onSubmitted: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
