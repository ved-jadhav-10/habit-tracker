import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/today_provider.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/event_logic.dart';
import '../providers.dart';
import 'event_form_sheet.dart';

/// A week strip with the selected day's events listed underneath.
class ScheduleView extends ConsumerStatefulWidget {
  const ScheduleView({super.key});

  @override
  ConsumerState<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends ConsumerState<ScheduleView> {
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final selected = _selected ?? dateOnly(today);
    final events = ref.watch(allEventsProvider).value ?? const <Event>[];
    final weekStart = startOfWeek(selected);
    final week = [for (var i = 0; i < 7; i++) DateTime(weekStart.year, weekStart.month, weekStart.day + i)];
    final dayEvents = eventsOn(events, selected);

    void shiftWeek(int weeks) =>
        setState(() => _selected = DateTime(selected.year, selected.month, selected.day + 7 * weeks));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
          child: Row(children: [
            Expanded(
              child: Text(DateFormat('MMMM yyyy').format(selected),
                  style: AppText.h3.copyWith(color: c.text)),
            ),
            IconButton(
              tooltip: 'Previous week',
              icon: Icon(LucideIcons.chevronLeft, size: 18, color: c.muted),
              onPressed: () => shiftWeek(-1),
            ),
            IconButton(
              tooltip: 'Next week',
              icon: Icon(LucideIcons.chevronRight, size: 18, color: c.muted),
              onPressed: () => shiftWeek(1),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            for (final d in week)
              Expanded(
                child: _DayCell(
                  date: d,
                  selected: isSameDay(d, selected),
                  isToday: isSameDay(d, today),
                  hasEvents: eventsOn(events, d).isNotEmpty,
                  onTap: () => setState(() => _selected = d),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
          child: Row(children: [
            Expanded(
              child: Text(DateFormat('EEEE, d MMMM').format(selected),
                  style: AppText.label.copyWith(color: c.muted)),
            ),
            TextButton.icon(
              onPressed: () => showEventForm(context, day: selected),
              icon: Icon(LucideIcons.plus, size: 16, color: c.text),
              label: Text('Add event', style: AppText.bodyMedium.copyWith(color: c.text)),
            ),
          ]),
        ),
        if (dayEvents.isEmpty)
          const EmptyState(icon: LucideIcons.calendar, message: 'Nothing scheduled.')
        else
          for (final e in dayEvents)
            _EventRow(event: e, onTap: () => showEventForm(context, day: selected, existing: e)),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.isToday,
    required this.hasEvents,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool isToday;
  final bool hasEvents;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: '${DateFormat('EEEE d MMMM').format(date)}${isToday ? ', today' : ''}${hasEvents ? ', has events' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(DateFormat('E').format(date).substring(0, 1),
                style: AppText.small.copyWith(color: c.muted)),
            const SizedBox(height: 4),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? c.text : Colors.transparent,
                shape: BoxShape.circle,
                border: isToday && !selected ? Border.all(color: c.text) : null,
              ),
              child: Text('${date.day}',
                  style: AppText.bodyMedium.copyWith(color: selected ? c.background : c.text)),
            ),
            const SizedBox(height: 4),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: hasEvents ? c.muted : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.onTap});
  final Event event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tag = c.tag(TagColor.values[event.color]);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: tag.background, borderRadius: BorderRadius.circular(8)),
            child: Icon(iconFor(event.icon), size: 18, color: tag.foreground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(event.title, style: AppText.bodyMedium.copyWith(color: c.text)),
              Text(formatRange(event), style: AppText.small.copyWith(color: c.muted)),
            ]),
          ),
          if (event.repeat.name != 'none') Icon(LucideIcons.repeat, semanticLabel: 'Repeats', size: 14, color: c.muted),
        ]),
      ),
    );
  }
}
