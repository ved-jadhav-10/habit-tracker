import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/placeholder_page.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderPage(title: 'Plan', icon: LucideIcons.calendarDays);
}
