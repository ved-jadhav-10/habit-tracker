import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';

/// Row of the nine tag colours. The value is the TagColor index.
class TagColorPicker extends StatelessWidget {
  const TagColorPicker({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final color in TagColor.values)
          Semantics(
            button: true,
            selected: color.index == value,
            label: color.name,
            child: GestureDetector(
              onTap: () => onChanged(color.index),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: c.tag(color).background,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: color.index == value ? c.text : c.border,
                      width: color.index == value ? 2 : 1),
                ),
                child: color.index == value
                    ? Icon(LucideIcons.check, size: 14, color: c.tag(color).foreground)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
