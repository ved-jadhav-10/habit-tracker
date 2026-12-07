import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// Big Notion-style page title with a line icon.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.icon, this.subtitle, this.trailing});

  final String title;
  final IconData? icon;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 34, color: c.text),
                  const SizedBox(height: 10),
                ],
                Semantics(header: true, child: Text(title, style: AppText.pageTitle.copyWith(color: c.text))),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: AppText.small.copyWith(color: c.muted)),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
