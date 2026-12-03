import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/providers.dart';
import '../../../core/notifications/providers.dart';
import '../../../core/services/backup_actions.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/settings/providers.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../onboarding/ui/onboarding_screen.dart';
import '../../schedule/domain/event_logic.dart' show formatMinutes;
import '../../track/modules.dart';
import '../../workouts/domain/rest_timer.dart';
import '../../workouts/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final mode = ref.watch(themeModeProvider);
    final hidden = ref.watch(hiddenModulesProvider);
    final sleepGoal = ref.watch(sleepGoalProvider);
    final restSeconds = ref.watch(restSecondsProvider);
    final eventLead = ref.watch(eventLeadProvider);
    final checkIn = ref.watch(checkInProvider);
    final settings = ref.read(settingsRepositoryProvider);

    Future<void> setHidden(String id, bool visible) {
      final next = {...hidden};
      visible ? next.remove(id) : next.add(id);
      return settings.set('hidden_modules', (next.toList()..sort()).join(','));
    }

    return SubPageScaffold(
      children: [
        const PageHeader(title: 'Settings', icon: LucideIcons.settings),
        _section(context, 'Appearance'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ChoiceChips<ThemeMode>(
            options: ThemeMode.values,
            selected: {mode},
            labelOf: (m) => switch (m) {
              ThemeMode.system => 'System',
              ThemeMode.light => 'Light',
              ThemeMode.dark => 'Dark',
            },
            onTap: (m) => settings.set('theme_mode', m.name),
          ),
        ),
        _section(context, 'Sleep goal'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ChoiceChips<double>(
            options: sleepGoalOptions,
            selected: {sleepGoal},
            labelOf: sleepGoalLabel,
            onTap: (h) => settings.set('sleep_goal', '$h'),
          ),
        ),
        _section(context, 'Rest between sets'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ChoiceChips<int>(
            options: restOptions,
            selected: {restSeconds},
            labelOf: restLabel,
            onTap: (s) => settings.set('rest_seconds', '$s'),
          ),
        ),
        _section(context, 'Reminders'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text('Before timed events and tasks. Habit reminders are set on each habit.',
              style: AppText.small.copyWith(color: c.muted)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ChoiceChips<int>(
            options: eventLeadOptions,
            selected: {eventLead},
            labelOf: eventLeadLabel,
            onTap: (m) => settings.set('event_reminder', '$m'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Daily check-in', style: AppText.bodyMedium.copyWith(color: c.text)),
                Text('A nudge to log your mood, sleep and habits.', style: AppText.small.copyWith(color: c.muted)),
              ]),
            ),
            OutlinedButton(
              onPressed: () async {
                final current = checkIn ?? 21 * 60;
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
                );
                if (picked != null) await settings.set('checkin_minutes', '${picked.hour * 60 + picked.minute}');
              },
              child: Text(checkIn == null ? 'Off' : formatMinutes(checkIn), style: AppText.bodyMedium.copyWith(color: c.text)),
            ),
            if (checkIn != null)
              IconButton(
                tooltip: 'Turn off check-in',
                icon: Icon(LucideIcons.x, size: 16, color: c.muted),
                onPressed: () => settings.remove('checkin_minutes'),
              )
            else
              const SizedBox(width: 12),
          ]),
        ),
        _section(context, 'Track pages'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: Text('Switch off the ones you do not use.', style: AppText.small.copyWith(color: c.muted)),
        ),
        for (final m in trackModules)
          SwitchListTile(
            secondary: Icon(m.icon, size: 20, color: c.text),
            title: Text(m.name, style: AppText.body.copyWith(color: c.text)),
            value: !hidden.contains(m.id),
            onChanged: (v) => setHidden(m.id, v),
          ),
        _section(context, 'Your data'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            'Everything is stored on this phone. Save a backup file to keep it safe or move to a new phone.',
            style: AppText.small.copyWith(color: c.muted),
          ),
        ),
        _action(
          context,
          icon: LucideIcons.share,
          label: 'Export backup',
          onTap: () => _export(context, ref),
        ),
        _action(
          context,
          icon: LucideIcons.upload,
          label: 'Restore from backup',
          onTap: () => _restore(context, ref),
        ),
        _section(context, 'About'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text('Habit Tracker. Made to stay simple.', style: AppText.small.copyWith(color: c.muted)),
        ),
      ],
    );
  }

  Widget _section(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Text(title, style: AppText.h3.copyWith(color: context.colors.text)),
      );

  Widget _action(BuildContext context,
      {required IconData icon, required String label, required VoidCallback onTap}) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(children: [
          Icon(icon, size: 20, color: c.text),
          const SizedBox(width: 14),
          Text(label, style: AppText.bodyMedium.copyWith(color: c.text)),
        ]),
      ),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await BackupActions(ref.read(appDatabaseProvider)).exportAndShare();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not create the backup: $e')));
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restore a backup?'),
        content: const Text('This replaces everything currently in the app with the contents of the file.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Choose file')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final restored = await BackupActions(ref.read(appDatabaseProvider)).pickAndRestore();
      if (restored) messenger.showSnackBar(const SnackBar(content: Text('Backup restored')));
    } on BackupException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not restore: $e')));
    }
  }
}
