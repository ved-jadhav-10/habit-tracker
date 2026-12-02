import '../../../core/db/tables/habits.dart';

/// A ready-made habit the user can start from in the create form.
class HabitTemplate {
  const HabitTemplate({
    required this.name,
    required this.icon,
    required this.color,
    this.type = HabitType.check,
    this.target = 1,
    this.unit = '',
  });

  final String name;
  final String icon;
  final int color; // TagColor index
  final HabitType type;
  final double target;
  final String unit;
}

const habitTemplates = [
  HabitTemplate(name: 'Drink water', icon: 'glass-water', color: 5, type: HabitType.count, target: 8, unit: 'glasses'),
  HabitTemplate(name: 'Walk', icon: 'footprints', color: 4, type: HabitType.count, target: 8000, unit: 'steps'),
  HabitTemplate(name: 'Meditate', icon: 'brain', color: 6, type: HabitType.duration, target: 10),
  HabitTemplate(name: 'Read', icon: 'book-open', color: 2, type: HabitType.duration, target: 20),
  HabitTemplate(name: 'Stretch', icon: 'activity', color: 7, type: HabitType.duration, target: 10),
  HabitTemplate(name: 'Practise a language', icon: 'languages', color: 3, type: HabitType.duration, target: 15),
  HabitTemplate(name: 'Take supplements', icon: 'pill', color: 3),
  HabitTemplate(name: 'Journal', icon: 'notebook-pen', color: 1),
  HabitTemplate(name: 'Cold shower', icon: 'shower', color: 5),
  HabitTemplate(name: 'No sugar', icon: 'ban', color: 8, type: HabitType.avoid),
  HabitTemplate(name: 'No smoking', icon: 'cigarette-off', color: 0, type: HabitType.avoid),
  HabitTemplate(name: 'No alcohol', icon: 'wine-off', color: 0, type: HabitType.avoid),
];
