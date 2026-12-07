import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// A big number with a small label underneath, for stats rows.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Read as one phrase: "Current streak, 5d".
    return Semantics(
      container: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppText.monoLarge.copyWith(color: c.text)),
          const SizedBox(height: 2),
          Text(label, style: AppText.small.copyWith(color: c.muted)),
        ],
      ),
    );
  }
}
