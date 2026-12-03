import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/life.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/choice_chips.dart';
import '../providers.dart';

const readLabels = {
  ReadStatus.toRead: 'To read',
  ReadStatus.reading: 'Reading',
  ReadStatus.finished: 'Finished',
};

const watchStatusLabels = {
  WatchStatus.want: 'Want to watch',
  WatchStatus.watching: 'Watching',
  WatchStatus.watched: 'Watched',
  WatchStatus.dropped: 'Dropped',
};

const watchKindLabels = {
  WatchKind.movie: 'Movie',
  WatchKind.series: 'Series',
  WatchKind.documentary: 'Documentary',
  WatchKind.video: 'Video',
};

Future<void> showBookForm(BuildContext context, {Book? existing}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BookForm(existing: existing),
    );

Future<void> showWatchForm(BuildContext context, {WatchItem? existing}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _WatchForm(existing: existing),
    );

class _FormShell extends StatelessWidget {
  const _FormShell({required this.children, required this.onSave, this.onDelete});

  final List<Widget> children;
  final VoidCallback onSave;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ...children,
              const SizedBox(height: 20),
              Row(children: [
                if (onDelete != null)
                  TextButton.icon(
                    onPressed: onDelete,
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
                  onPressed: onSave,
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

Widget _label(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text, style: AppText.label.copyWith(color: context.colors.muted)),
    );

Widget _ratingChips(int value, ValueChanged<int> onChanged) => ChoiceChips<int>(
      options: const [1, 2, 3, 4, 5],
      selected: {value},
      labelOf: (r) => '$r',
      onTap: (r) => onChanged(value == r ? 0 : r),
    );

class _BookForm extends ConsumerStatefulWidget {
  const _BookForm({this.existing});
  final Book? existing;

  @override
  ConsumerState<_BookForm> createState() => _BookFormState();
}

class _BookFormState extends ConsumerState<_BookForm> {
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _author = TextEditingController(text: widget.existing?.author ?? '');
  late final _total = TextEditingController(text: _n(widget.existing?.totalPages));
  late final _read = TextEditingController(text: _n(widget.existing?.pagesRead));
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late ReadStatus _status = widget.existing?.status ?? ReadStatus.toRead;
  late int _rating = widget.existing?.rating ?? 0;
  bool _titleError = false;

  static String _n(int? v) => v == null || v == 0 ? '' : '$v';

  @override
  void dispose() {
    for (final c in [_title, _author, _total, _read, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    final today = dayKey(ref.read(todayProvider));
    await ref.read(readingRepositoryProvider).saveBook(
          id: widget.existing?.id,
          title: title,
          author: _author.text.trim(),
          totalPages: int.tryParse(_total.text.trim()) ?? 0,
          pagesRead: int.tryParse(_read.text.trim()) ?? 0,
          status: _status,
          rating: _rating,
          note: _note.text.trim(),
          // Keep the original finish day when editing a book that was already finished.
          today: widget.existing?.finishedDay ?? today,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return _FormShell(
      onSave: _save,
      onDelete: widget.existing == null
          ? null
          : () async {
              await ref.read(readingRepositoryProvider).deleteBook(widget.existing!.id);
              if (context.mounted) Navigator.pop(context);
            },
      children: [
        TextField(
          controller: _title,
          autofocus: widget.existing == null,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: 'Book title', errorText: _titleError ? 'Give it a title' : null),
          onChanged: (_) {
            if (_titleError) setState(() => _titleError = false);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _author,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Author'),
        ),
        _label(context, 'STATUS'),
        ChoiceChips<ReadStatus>(
          options: ReadStatus.values,
          selected: {_status},
          labelOf: (s) => readLabels[s]!,
          onTap: (s) => setState(() => _status = s),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _read,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Pages read'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _total,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total pages'),
            ),
          ),
        ]),
        _label(context, 'RATING'),
        _ratingChips(_rating, (r) => setState(() => _rating = r)),
        const SizedBox(height: 16),
        TextField(
          controller: _note,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Notes'),
        ),
      ],
    );
  }
}

class _WatchForm extends ConsumerStatefulWidget {
  const _WatchForm({this.existing});
  final WatchItem? existing;

  @override
  ConsumerState<_WatchForm> createState() => _WatchFormState();
}

class _WatchFormState extends ConsumerState<_WatchForm> {
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _platform = TextEditingController(text: widget.existing?.platform ?? '');
  late final _season = TextEditingController(text: _n(widget.existing?.season));
  late final _episode = TextEditingController(text: _n(widget.existing?.episode));
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late WatchKind _kind = widget.existing?.kind ?? WatchKind.movie;
  late WatchStatus _status = widget.existing?.status ?? WatchStatus.want;
  late int _rating = widget.existing?.rating ?? 0;
  bool _titleError = false;

  static String _n(int? v) => v == null || v == 0 ? '' : '$v';

  @override
  void dispose() {
    for (final c in [_title, _platform, _season, _episode, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    await ref.read(readingRepositoryProvider).saveWatchItem(
          id: widget.existing?.id,
          title: title,
          kind: _kind,
          status: _status,
          season: _kind == WatchKind.series ? int.tryParse(_season.text.trim()) ?? 0 : 0,
          episode: _kind == WatchKind.series ? int.tryParse(_episode.text.trim()) ?? 0 : 0,
          rating: _rating,
          platform: _platform.text.trim(),
          note: _note.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return _FormShell(
      onSave: _save,
      onDelete: widget.existing == null
          ? null
          : () async {
              await ref.read(readingRepositoryProvider).deleteWatchItem(widget.existing!.id);
              if (context.mounted) Navigator.pop(context);
            },
      children: [
        TextField(
          controller: _title,
          autofocus: widget.existing == null,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: 'Title', errorText: _titleError ? 'Give it a title' : null),
          onChanged: (_) {
            if (_titleError) setState(() => _titleError = false);
          },
        ),
        _label(context, 'TYPE'),
        ChoiceChips<WatchKind>(
          options: WatchKind.values,
          selected: {_kind},
          labelOf: (k) => watchKindLabels[k]!,
          onTap: (k) => setState(() => _kind = k),
        ),
        _label(context, 'STATUS'),
        ChoiceChips<WatchStatus>(
          options: WatchStatus.values,
          selected: {_status},
          labelOf: (s) => watchStatusLabels[s]!,
          onTap: (s) => setState(() => _status = s),
        ),
        if (_kind == WatchKind.series) ...[
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _season,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Season'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _episode,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Episode'),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _platform,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Where to watch'),
        ),
        _label(context, 'RATING'),
        _ratingChips(_rating, (r) => setState(() => _rating = r)),
        const SizedBox(height: 16),
        TextField(
          controller: _note,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Notes'),
        ),
      ],
    );
  }
}
