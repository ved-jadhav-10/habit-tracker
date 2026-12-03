import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/page_header.dart';

class _Module {
  const _Module(this.name, this.description, this.icon, this.route);
  final String name;
  final String description;
  final IconData icon;
  final String route;
}

/// Pages you can open from Track. Each new feature adds a row here.
const _modules = [
  _Module('Habits', 'Daily routines, streaks and history', LucideIcons.circleCheck, '/track/habits'),
  _Module('Food', 'Meals, calories and macros', LucideIcons.utensils, '/track/food'),
  _Module('Workouts', 'Routines and training log', LucideIcons.dumbbell, '/track/workouts'),
  _Module('Sleep', 'Bedtime, wake time and quality', LucideIcons.bed, '/track/sleep'),
  _Module('Mood & Journal', 'How the days feel, plus a journal', LucideIcons.smile, '/track/mood'),
  _Module('Body', 'Weight and measurements', LucideIcons.scale, '/track/body'),
];

class TrackScreen extends StatelessWidget {
  const TrackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: ListView(
        children: [
          const PageHeader(title: 'Track', icon: LucideIcons.layoutGrid),
          for (final m in _modules)
            InkWell(
              onTap: () => context.push(m.route),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(children: [
                  Icon(m.icon, size: 22, color: c.text),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.name, style: AppText.bodyMedium.copyWith(color: c.text)),
                        Text(m.description, style: AppText.small.copyWith(color: c.muted)),
                      ],
                    ),
                  ),
                  Icon(LucideIcons.chevronRight, size: 16, color: c.muted),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
