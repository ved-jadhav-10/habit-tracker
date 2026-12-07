import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/providers.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';

const _questions = [
  ('wins', 'What went well this week?'),
  ('struggles', 'What was hard?'),
  ('focus', 'What is the focus for next week?'),
];

/// Three reflection questions for the week starting at [weekKey], saved with the other settings.
class WeeklyReviewCard extends ConsumerStatefulWidget {
  const WeeklyReviewCard({super.key, required this.weekKey});

  final String weekKey;

  @override
  ConsumerState<WeeklyReviewCard> createState() => _WeeklyReviewCardState();
}

class _WeeklyReviewCardState extends ConsumerState<WeeklyReviewCard> {
  bool _open = false;
  final _controllers = {for (final q in _questions) q.$1: TextEditingController()};
  bool _loaded = false;

  String _key(String q) => 'review_${widget.weekKey}_$q';

  @override
  void didUpdateWidget(WeeklyReviewCard old) {
    super.didUpdateWidget(old);
    if (old.weekKey != widget.weekKey) _loaded = false;
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repo = ref.read(settingsRepositoryProvider);
    for (final q in _questions) {
      final text = _controllers[q.$1]!.text.trim();
      if (text.isEmpty) {
        await repo.remove(_key(q.$1));
      } else {
        await repo.set(_key(q.$1), text);
      }
    }
    if (mounted) {
      setState(() => _open = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Review saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(settingsProvider).value;
    // Fill the fields once per week, when the saved answers arrive.
    if (settings != null && !_loaded) {
      _loaded = true;
      for (final q in _questions) {
        _controllers[q.$1]!.text = settings[_key(q.$1)] ?? '';
      }
    }
    final answered = _questions.any((q) => (settings?[_key(q.$1)] ?? '').isNotEmpty);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(LucideIcons.notebookPen, size: 18, color: c.text),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Weekly review', style: AppText.bodyMedium.copyWith(color: c.text)),
                ),
                Text(answered ? 'Written' : 'Not yet', style: AppText.small.copyWith(color: c.muted)),
                const SizedBox(width: 8),
                Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    semanticLabel: _open ? 'Expanded' : 'Collapsed', size: 16, color: c.muted),
              ]),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final q in _questions) ...[
                  Text(q.$2, style: AppText.small.copyWith(color: c.muted)),
                  const SizedBox(height: 4),
                  Semantics(
                    label: q.$2,
                    child: TextField(
                      controller: _controllers[q.$1],
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.text,
                      foregroundColor: c.background,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: _save,
                    child: const Text('Save review'),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}
