import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A page listed on the Track tab. [id] is also the route segment under /track.
class TrackModule {
  const TrackModule(this.id, this.name, this.description, this.icon);

  final String id;
  final String name;
  final String description;
  final IconData icon;

  String get route => '/track/$id';
}

/// Every Track page. Each new feature adds a row here.
const trackModules = [
  TrackModule('habits', 'Habits', 'Daily routines, streaks and history', LucideIcons.circleCheck),
  TrackModule('food', 'Food', 'Meals, calories and macros', LucideIcons.utensils),
  TrackModule('workouts', 'Workouts', 'Routines and training log', LucideIcons.dumbbell),
  TrackModule('sleep', 'Sleep', 'Bedtime, wake time and quality', LucideIcons.bed),
  TrackModule('fasting', 'Fasting', 'Intermittent fasting timer', LucideIcons.hourglass),
  TrackModule('mood', 'Mood & Journal', 'How the days feel, plus a journal', LucideIcons.smile),
  TrackModule('body', 'Body', 'Weight and measurements', LucideIcons.scale),
  TrackModule('focus', 'Focus', 'Timed focus blocks for deep work', LucideIcons.focus),
  TrackModule('goals', 'Goals', 'Long-term goals and milestones', LucideIcons.target),
  TrackModule('finance', 'Finance', 'Income, spending and categories', LucideIcons.wallet),
  TrackModule('reading', 'Reading & Watchlist', 'Books, movies and series', LucideIcons.bookOpen),
];
