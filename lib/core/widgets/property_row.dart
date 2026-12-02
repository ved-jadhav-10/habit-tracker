import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// A label and a value on one row, like a Notion page property.
class PropertyRow extends StatelessWidget {
  const PropertyRow({super.key, required this.label, required this.value, this.icon, this.onTap});

  final String label;
  final Widget value;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: c.muted),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(label,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.small.copyWith(color: c.muted)),
                  ),
                ],
              ),
            ),
            Expanded(child: Align(alignment: Alignment.centerLeft, child: value)),
          ],
        ),
      ),
    );
  }
}
