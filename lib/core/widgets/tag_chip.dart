import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// Small coloured label, like a Notion select option.
class TagChip extends StatelessWidget {
  const TagChip({super.key, required this.label, this.color = TagColor.gray, this.icon});

  final String label;
  final TagColor color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = context.colors.tag(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: style.foreground),
            const SizedBox(width: 4),
          ],
          Text(label, style: AppText.label.copyWith(color: style.foreground)),
        ],
      ),
    );
  }
}
