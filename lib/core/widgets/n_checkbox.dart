import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';

/// Square Notion-style checkbox.
class NCheckbox extends StatelessWidget {
  const NCheckbox({super.key, required this.value, required this.onChanged, this.size = 20, this.label});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final double size;

  /// What the checkbox is for, read out by screen readers.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: label,
      checked: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: value ? c.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: value ? c.accent : c.muted, width: 1.5),
            ),
            child: value ? Icon(LucideIcons.check, size: size - 6, color: Colors.white) : null,
          ),
        ),
      ),
    );
  }
}
