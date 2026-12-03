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
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/progress_bar.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../providers.dart';
import 'item_forms.dart';

class ReadingScreen extends ConsumerStatefulWidget {
  const ReadingScreen({super.key});

  @override
  ConsumerState<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends ConsumerState<ReadingScreen> {
  bool _watchlist = false;

  @override
  Widget build(BuildContext context) {
    final books = ref.watch(booksProvider).value ?? const <Book>[];
    final items = ref.watch(watchlistProvider).value ?? const <WatchItem>[];
    final today = ref.watch(todayProvider);
    final monthKey = dayKey(today).substring(0, 7);
    final finishedThisMonth = books.where((b) => b.finishedDay?.startsWith(monthKey) ?? false).length;

    return SubPageScaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _watchlist ? showWatchForm(context) : showBookForm(context),
        icon: const Icon(LucideIcons.plus),
        label: Text(_watchlist ? 'Add to watchlist' : 'Add book'),
      ),
      children: [
        PageHeader(
          title: 'Reading & Watchlist',
          icon: LucideIcons.bookOpen,
          subtitle: _watchlist ? 'Movies, series and videos' : '$finishedThisMonth finished this month',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ChoiceChips<bool>(
              options: const [false, true],
              selected: {_watchlist},
              labelOf: (w) => w ? 'Watchlist' : 'Books',
              onTap: (w) => setState(() => _watchlist = w),
            ),
          ),
        ),
        if (!_watchlist) ...[
          if (books.isEmpty)
            const EmptyState(icon: LucideIcons.bookOpen, message: 'No books yet.\nAdd what you are reading or want to read.'),
          for (final status in [ReadStatus.reading, ReadStatus.toRead, ReadStatus.finished])
            ..._bookGroup(context, status, books.where((b) => b.status == status).toList()),
        ] else ...[
          if (items.isEmpty)
            const EmptyState(icon: LucideIcons.clapperboard, message: 'Nothing on the list yet.\nAdd something to watch.'),
          for (final status in [WatchStatus.watching, WatchStatus.want, WatchStatus.watched, WatchStatus.dropped])
            ..._watchGroup(context, status, items.where((i) => i.status == status).toList()),
        ],
      ],
    );
  }

  List<Widget> _heading(BuildContext context, String text, int count) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Text('${text.toUpperCase()} ($count)', style: AppText.label.copyWith(color: context.colors.muted)),
        ),
      ];

  List<Widget> _bookGroup(BuildContext context, ReadStatus status, List<Book> books) {
    if (books.isEmpty) return const [];
    final c = context.colors;
    return [
      ..._heading(context, readLabels[status]!, books.length),
      for (final b in books)
        InkWell(
          onTap: () => showBookForm(context, existing: b),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(LucideIcons.book, size: 18, color: c.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.title, style: AppText.bodyMedium.copyWith(color: c.text)),
                  if (b.author.isNotEmpty) Text(b.author, style: AppText.small.copyWith(color: c.muted)),
                  if (b.status == ReadStatus.reading && b.totalPages > 0) ...[
                    const SizedBox(height: 6),
                    ProgressBar(value: b.pagesRead / b.totalPages, height: 4),
                    const SizedBox(height: 2),
                    Text('${b.pagesRead} of ${b.totalPages} pages',
                        style: AppText.small.copyWith(color: c.muted)),
                  ],
                ]),
              ),
              if (b.rating > 0) Text('${b.rating}/5', style: AppText.mono.copyWith(color: c.muted, fontSize: 12)),
            ]),
          ),
        ),
    ];
  }

  List<Widget> _watchGroup(BuildContext context, WatchStatus status, List<WatchItem> items) {
    if (items.isEmpty) return const [];
    final c = context.colors;
    return [
      ..._heading(context, watchStatusLabels[status]!, items.length),
      for (final w in items)
        InkWell(
          onTap: () => showWatchForm(context, existing: w),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(children: [
              Icon(w.kind == WatchKind.series ? LucideIcons.tv : LucideIcons.clapperboard, size: 18, color: c.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(w.title, style: AppText.bodyMedium.copyWith(color: c.text)),
                  Text(
                    [
                      watchKindLabels[w.kind]!,
                      if (w.kind == WatchKind.series && w.season > 0) 'S${w.season} E${w.episode}',
                      if (w.platform.isNotEmpty) w.platform,
                    ].join(' · '),
                    style: AppText.small.copyWith(color: c.muted),
                  ),
                ]),
              ),
              if (w.rating > 0) Text('${w.rating}/5', style: AppText.mono.copyWith(color: c.muted, fontSize: 12)),
            ]),
          ),
        ),
    ];
  }
}
