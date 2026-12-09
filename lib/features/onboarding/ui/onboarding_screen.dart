import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/providers.dart';
import '../../../core/services/backup_actions.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/settings/providers.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../food/domain/nutrition.dart';
import '../../habits/domain/habit_templates.dart';
import '../../habits/providers.dart';
import '../../track/modules.dart';

/// Settings key that marks the first-run welcome as done.
const onboardedKey = 'onboarded';

const sleepGoalOptions = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0];

/// "7h" or "7h 30m".
String sleepGoalLabel(double h) => h == h.roundToDouble() ? '${h.toInt()}h' : '${h.floor()}h 30m';

/// First-run welcome: pick pages, starter habits and daily goals.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _step = 0;
  final Set<String> _modules = {for (final m in trackModules) m.id};
  final Set<HabitTemplate> _habits = {};
  final _kcal = TextEditingController(text: whole(const FoodGoals().kcal));
  final _protein = TextEditingController(text: whole(const FoodGoals().protein));
  double _sleep = 8;
  bool _saving = false;

  static const _stepCount = 4;

  @override
  void dispose() {
    _pages.dispose();
    _kcal.dispose();
    _protein.dispose();
    super.dispose();
  }

  void _go(int step) {
    setState(() => _step = step);
    _pages.animateToPage(step, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final settings = ref.read(settingsRepositoryProvider);
    final hidden = [for (final m in trackModules) if (!_modules.contains(m.id)) m.id];
    await settings.set('hidden_modules', hidden.join(','));
    final kcal = double.tryParse(_kcal.text.trim());
    if (kcal != null && kcal > 0) await settings.set('goal_kcal', whole(kcal));
    final protein = double.tryParse(_protein.text.trim());
    if (protein != null && protein > 0) await settings.set('goal_protein', whole(protein));
    await settings.set('sleep_goal', '$_sleep');
    final habits = ref.read(habitRepositoryProvider);
    for (final t in habitTemplates.where(_habits.contains)) {
      await habits.create(name: t.name, icon: t.icon, color: t.color, type: t.type, target: t.target, unit: t.unit);
    }
    await settings.set(onboardedKey, '1');
    widget.onDone();
  }

  Future<void> _restore() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final restored = await BackupActions(ref.read(appDatabaseProvider)).pickAndRestore();
      if (!restored) return;
      await ref.read(settingsRepositoryProvider).set(onboardedKey, '1');
      widget.onDone();
    } on BackupException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not restore: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(children: [
              for (var i = 0; i < _stepCount; i++)
                Expanded(
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i <= _step ? c.text : c.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              physics: const NeverScrollableScrollPhysics(),
              children: [_welcome(context), _modulesStep(context), _habitsStep(context), _goalsStep(context)],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(children: [
              // Takes the space the main button leaves, so a narrow phone cuts the label short
              // instead of overflowing.
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _step > 0
                      ? TextButton(
                          onPressed: () => _go(_step - 1),
                          child: Text('Back', style: AppText.bodyMedium.copyWith(color: c.muted)),
                        )
                      : TextButton(
                          onPressed: _restore,
                          child: Text(
                            'Restore a backup',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bodyMedium.copyWith(color: c.muted),
                          ),
                        ),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.text,
                  foregroundColor: c.background,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                onPressed: _saving ? null : () => _step == _stepCount - 1 ? _finish() : _go(_step + 1),
                child: Text(switch (_step) {
                  0 => 'Get started',
                  const (_stepCount - 1) => 'Start',
                  _ => 'Next',
                }),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _stepBody(BuildContext context, {required String title, String? subtitle, required List<Widget> children}) {
    final c = context.colors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      children: [
        Text(title, style: AppText.h1.copyWith(color: c.text)),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(subtitle, style: AppText.body.copyWith(color: c.muted)),
        ],
        const SizedBox(height: 20),
        ...children,
      ],
    );
  }

  Widget _welcome(BuildContext context) {
    final c = context.colors;
    Widget point(IconData icon, String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 22, color: c.text),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.bodyMedium.copyWith(color: c.text)),
                Text(text, style: AppText.small.copyWith(color: c.muted)),
              ]),
            ),
          ]),
        );
    return _stepBody(
      context,
      title: 'Welcome',
      subtitle: 'One quiet place for your habits, plans and health. Everything stays on this phone.',
      children: [
        point(LucideIcons.sun, 'Today', 'Your habits, tasks, meals and sleep at a glance.'),
        point(LucideIcons.calendarDays, 'Plan', 'A to-do list and a simple calendar.'),
        point(LucideIcons.layoutGrid, 'Track', 'Pages for food, workouts, mood, money and more.'),
        point(LucideIcons.chartNoAxesColumn, 'Insights', 'How your week and month went.'),
      ],
    );
  }

  Widget _modulesStep(BuildContext context) {
    final c = context.colors;
    return _stepBody(
      context,
      title: 'What do you want to track?',
      subtitle: 'Switch off what you do not need. You can change this later in Settings.',
      children: [
        for (final m in trackModules)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(m.icon, size: 20, color: c.text),
            title: Text(m.name, style: AppText.body.copyWith(color: c.text)),
            subtitle: Text(m.description, style: AppText.small.copyWith(color: c.muted)),
            value: _modules.contains(m.id),
            onChanged: (v) => setState(() => v ? _modules.add(m.id) : _modules.remove(m.id)),
          ),
      ],
    );
  }

  Widget _habitsStep(BuildContext context) {
    final c = context.colors;
    return _stepBody(
      context,
      title: 'Pick a few habits',
      subtitle: 'Start small. You can add your own later.',
      children: [
        for (final t in habitTemplates)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.trailing,
            secondary: Icon(iconFor(t.icon), size: 20, color: c.tag(TagColor.values[t.color]).foreground),
            title: Text(t.name, style: AppText.body.copyWith(color: c.text)),
            value: _habits.contains(t),
            onChanged: (v) => setState(() => v == true ? _habits.add(t) : _habits.remove(t)),
          ),
      ],
    );
  }

  Widget _goalsStep(BuildContext context) {
    final c = context.colors;
    return _stepBody(
      context,
      title: 'Daily goals',
      subtitle: 'Rough numbers are fine. Change them any time.',
      children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _kcal,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Calories (kcal)'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _protein,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Protein (g)'),
            ),
          ),
        ]),
        const SizedBox(height: 24),
        Text('SLEEP PER NIGHT', style: AppText.label.copyWith(color: c.muted)),
        const SizedBox(height: 8),
        ChoiceChips<double>(
          options: sleepGoalOptions,
          selected: {_sleep},
          labelOf: sleepGoalLabel,
          onTap: (h) => setState(() => _sleep = h),
        ),
      ],
    );
  }
}
