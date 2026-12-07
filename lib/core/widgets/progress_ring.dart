import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';

/// A thin circular progress ring with content in the middle, for live timers.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.child, this.size = 220, this.done = false});

  final double value;
  final Widget child;
  final double size;

  /// Draws the ring in green once the goal is reached.
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        // The time inside the ring says it all; skip the bare percentage.
        ExcludeSemantics(
          child: SizedBox.expand(
            child: CircularProgressIndicator(
              value: value.clamp(0.0, 1.0),
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: done ? c.tag(TagColor.green).foreground : c.text,
              backgroundColor: c.border,
            ),
          ),
        ),
        child,
      ]),
    );
  }
}
