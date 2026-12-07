import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';

/// Face icons for moods 1 to 5, worst to best.
const moodIcons = [LucideIcons.frown, LucideIcons.annoyed, LucideIcons.meh, LucideIcons.smile, LucideIcons.laugh];

const moodLabels = ['Awful', 'Low', 'Okay', 'Good', 'Great'];

/// Five faces to pick a mood from. [value] is 0 when nothing is chosen.
class MoodPicker extends StatelessWidget {
  const MoodPicker({super.key, required this.value, required this.onChanged, this.size = 30});

  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 5; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: value == i + 1,
              label: moodLabels[i],
              excludeSemantics: true,
              onTap: () => onChanged(value == i + 1 ? 0 : i + 1),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onChanged(value == i + 1 ? 0 : i + 1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                  decoration: BoxDecoration(
                    color: value == i + 1 ? c.hover : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: value == i + 1 ? c.text : Colors.transparent),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(moodIcons[i], size: size, color: value == 0 || value == i + 1 ? c.text : c.muted),
                        const SizedBox(height: 4),
                        Text(moodLabels[i], style: AppText.small.copyWith(color: c.muted, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
