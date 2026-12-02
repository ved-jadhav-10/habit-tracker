import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';

/// Thin progress bar. The value runs from 0 to 1.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.height = 6, this.color});

  final double value;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: c.hover,
        valueColor: AlwaysStoppedAnimation(color ?? c.accent),
      ),
    );
  }
}
