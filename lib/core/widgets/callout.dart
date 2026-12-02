import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// Tinted box with an icon, for tips and summaries.
class Callout extends StatelessWidget {
  const Callout({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.muted),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.body.copyWith(color: c.text))),
        ],
      ),
    );
  }
}
