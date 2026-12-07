import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// Collapsible section with a chevron, like a Notion toggle.
class ToggleSection extends StatefulWidget {
  const ToggleSection({
    super.key,
    required this.title,
    required this.child,
    this.initiallyOpen = true,
    this.trailing,
  });

  final String title;
  final Widget child;
  final bool initiallyOpen;
  final Widget? trailing;

  @override
  State<ToggleSection> createState() => _ToggleSectionState();
}

class _ToggleSectionState extends State<ToggleSection> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                AnimatedRotation(
                  turns: _open ? 0.25 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(LucideIcons.chevronRight,
                      semanticLabel: _open ? 'Expanded' : 'Collapsed', size: 16, color: c.muted),
                ),
                const SizedBox(width: 6),
                Expanded(child: Text(widget.title, style: AppText.h3.copyWith(color: c.text))),
                ?widget.trailing,
              ],
            ),
          ),
        ),
        if (_open) widget.child,
      ],
    );
  }
}
