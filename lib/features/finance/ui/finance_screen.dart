import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/progress_bar.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../domain/finance_logic.dart';
import '../providers.dart';
import 'transaction_form_sheet.dart';

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final month = DateTime(today.year, today.month + _offset, 1);
    final transactions = ref.watch(monthTransactionsProvider(dayKey(month))).value ?? const <Transaction>[];
    final summary = summarize(transactions);
    final maxCategory = summary.byCategory.isEmpty ? 1.0 : summary.byCategory.first.value;

    return SubPageScaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTransactionForm(context, day: _offset == 0 ? today : month),
        icon: const Icon(LucideIcons.plus),
        label: const Text('Add'),
      ),
      children: [
        const PageHeader(title: 'Finance', icon: LucideIcons.wallet, subtitle: 'Money in and out'),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Row(children: [
            IconButton(
              tooltip: 'Previous month',
              icon: Icon(LucideIcons.chevronLeft, size: 18, color: c.muted),
              onPressed: () => setState(() => _offset--),
            ),
            Expanded(
              child: Text(DateFormat('MMMM yyyy').format(month),
                  textAlign: TextAlign.center, style: AppText.h3.copyWith(color: c.text)),
            ),
            IconButton(
              tooltip: 'Next month',
              icon: Icon(LucideIcons.chevronRight, size: 18, color: c.muted),
              onPressed: () => setState(() => _offset++),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(child: StatTile(value: formatMoney(summary.income), label: 'Income')),
            Expanded(child: StatTile(value: formatMoney(summary.expense), label: 'Spent')),
            Expanded(child: StatTile(value: formatMoney(summary.net), label: 'Net')),
          ]),
        ),
        if (transactions.isEmpty)
          const EmptyState(icon: LucideIcons.wallet, message: 'Nothing recorded this month.')
        else ...[
          if (summary.byCategory.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text('Spending by category', style: AppText.h3.copyWith(color: c.text)),
            ),
            for (final e in summary.byCategory)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(e.key, style: AppText.body.copyWith(color: c.text))),
                    Text(formatMoney(e.value), style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
                  ]),
                  const SizedBox(height: 4),
                  ProgressBar(value: e.value / maxCategory, height: 4),
                ]),
              ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text('Transactions', style: AppText.h3.copyWith(color: c.text)),
          ),
          for (final t in transactions)
            InkWell(
              onTap: () => showTransactionForm(context, day: parseDay(t.day), existing: t),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(children: [
                  SizedBox(
                    width: 56,
                    child: Text(DateFormat('d MMM').format(parseDay(t.day)),
                        style: AppText.small.copyWith(color: c.muted)),
                  ),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.category, style: AppText.bodyMedium.copyWith(color: c.text)),
                      if (t.note.isNotEmpty)
                        Text(t.note, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: AppText.small.copyWith(color: c.muted)),
                    ]),
                  ),
                  Text(
                    '${t.isIncome ? '+' : '-'}${formatMoney(t.amount)}',
                    style: AppText.mono.copyWith(
                      color: t.isIncome ? c.tag(TagColor.green).foreground : c.text,
                      fontSize: 13,
                    ),
                  ),
                ]),
              ),
            ),
        ],
      ],
    );
  }
}
