import '../../../core/db/app_database.dart';
import '../../../core/db/tables/events.dart';
import '../../../core/utils/dates.dart';

/// Whether [event] happens on [date], including repeats.
bool occursOn(Event event, DateTime date) {
  final first = parseDay(event.day);
  final d = dateOnly(date);
  if (d.isBefore(first)) return false;
  if (event.repeatUntil != null && dayKey(d).compareTo(event.repeatUntil!) > 0) return false;

  switch (event.repeat) {
    case EventRepeat.none:
      return isSameDay(d, first);
    case EventRepeat.daily:
      return true;
    case EventRepeat.weekdays:
      return d.weekday <= DateTime.friday;
    case EventRepeat.weekly:
      return d.weekday == first.weekday;
    case EventRepeat.monthly:
      return d.day == first.day;
  }
}

/// The events on [date]: all-day first, then by start time.
List<Event> eventsOn(List<Event> events, DateTime date) {
  final list = events.where((e) => occursOn(e, date)).toList();
  list.sort((a, b) {
    final x = a.startMinute ?? -1;
    final y = b.startMinute ?? -1;
    return x != y ? x.compareTo(y) : a.title.compareTo(b.title);
  });
  return list;
}

/// "09:30" for minutes from midnight.
String formatMinutes(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

/// "09:00 - 10:30", "09:00", or "All day".
String formatRange(Event e) {
  if (e.startMinute == null) return 'All day';
  if (e.endMinute == null) return formatMinutes(e.startMinute!);
  return '${formatMinutes(e.startMinute!)} - ${formatMinutes(e.endMinute!)}';
}
