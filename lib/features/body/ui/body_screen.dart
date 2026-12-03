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
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../domain/body_logic.dart';
import '../providers.dart';
import 'body_form_sheet.dart';
import 'weight_chart.dart';

class BodyScreen extends ConsumerWidget {
  const BodyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final logs = ref.watch(bodyLogsProvider).value ?? const <BodyLog>[];
    final from = dayKey(today.subtract(const Duration(days: 29)));
    final month = logs.where((l) => l.day.compareTo(from) >= 0).toList();
    final latest = weighIns(logs).lastOrNull;
    final change = weightChange(month);
    final todayLog = logs.where((l) => l.day == dayKey(today)).firstOrNull;

    return SubPageScaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showBodyForm(context, day: today, existing: todayLog),
        icon: const Icon(LucideIcons.scale),
        label: Text(todayLog == null ? 'Log today' : 'Edit today'),
      ),
      children: [
        const PageHeader(title: 'Body', icon: LucideIcons.scale, subtitle: 'Weight and measurements'),
        if (logs.isEmpty)
          const EmptyState(
            icon: LucideIcons.scale,
            message: 'Nothing logged yet.\nTap the button to add a weigh-in.',
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Expanded(
                child: StatTile(
                  value: latest == null ? '-' : '${formatNumber(latest.weight!)} kg',
                  label: 'Latest weight',
                ),
              ),
              Expanded(
                child: StatTile(
                  value: change == null ? '-' : '${formatChange(change)} kg',
                  label: 'Last 30 days',
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          WeightChart(logs: month),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('History', style: AppText.h3.copyWith(color: c.text)),
          ),
          const SizedBox(height: 6),
          for (final log in logs.take(30))
            _BodyRow(
              log: log,
              onTap: () => showBodyForm(context, day: parseDay(log.day), existing: log),
            ),
        ],
      ],
    );
  }
}

class _BodyRow extends StatelessWidget {
  const _BodyRow({required this.log, required this.onTap});
  final BodyLog log;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final parts = <String>[
      if (log.bodyFat != null) '${formatNumber(log.bodyFat!)}% fat',
      if (log.waist != null) 'waist ${formatNumber(log.waist!)}',
      if (log.chest != null) 'chest ${formatNumber(log.chest!)}',
      if (log.hips != null) 'hips ${formatNumber(log.hips!)}',
      if (log.arms != null) 'arms ${formatNumber(log.arms!)}',
    ];
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 72,
            child: Text(DateFormat('EEE d MMM').format(parseDay(log.day)),
                style: AppText.small.copyWith(color: c.muted)),
          ),
          Expanded(
            child: Text(parts.isEmpty ? 'Weight only' : parts.join(' · '),
                style: AppText.small.copyWith(color: c.muted)),
          ),
          Text(log.weight == null ? '-' : '${formatNumber(log.weight!)} kg',
              style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
        ]),
      ),
    );
  }
}
