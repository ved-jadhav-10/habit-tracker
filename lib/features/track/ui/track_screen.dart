import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/app_settings.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/page_header.dart';
import '../modules.dart';

class TrackScreen extends ConsumerWidget {
  const TrackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final hidden = ref.watch(hiddenModulesProvider);
    return SafeArea(
      child: ListView(
        children: [
          const PageHeader(title: 'Track', icon: LucideIcons.layoutGrid),
          for (final m in trackModules.where((m) => !hidden.contains(m.id)))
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
