import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// Row of selectable chips. Pass one selected value, or several for multi-select.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onTap,
    required this.labelOf,
  });

  final List<T> options;
  final Set<T> selected;
  final ValueChanged<T> onTap;
  final String Function(T) labelOf;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final o in options)
          Semantics(
            button: true,
            selected: selected.contains(o),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => onTap(o),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: selected.contains(o) ? c.hover : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: selected.contains(o) ? c.text : c.border),
                ),
                child: Text(labelOf(o),
                    style: AppText.small.copyWith(
                        color: c.text,
                        fontWeight: selected.contains(o) ? FontWeight.w600 : FontWeight.w400)),
              ),
            ),
          ),
      ],
    );
  }
}
