import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/progress_bar.dart';
import '../domain/rest_timer.dart';
import '../providers.dart';

/// Countdown shown at the bottom of a live workout after a set is ticked.
class RestBar extends ConsumerStatefulWidget {
  const RestBar({super.key});

  @override
  ConsumerState<RestBar> createState() => _RestBarState();
}

class _RestBarState extends ConsumerState<RestBar> {
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _sync(bool active) {
    if (active && _ticker == null) {
      _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
    } else if (!active) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _tick() {
    if (!mounted) return;
    final rest = ref.read(restTimerProvider);
    if (rest.active && rest.remaining(ref.read(clockProvider)()) == Duration.zero) {
      HapticFeedback.heavyImpact();
      ref.read(restTimerProvider.notifier).stop();
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rest = ref.watch(restTimerProvider);
    _sync(rest.active);
    if (!rest.active) return const SizedBox.shrink();
    final now = ref.read(clockProvider)();
    final timer = ref.read(restTimerProvider.notifier);

    Widget adjust(String label, int seconds) => TextButton(
          onPressed: () => timer.adjust(seconds),
          child: Text(label,
              semanticsLabel: '${seconds < 0 ? 'Subtract' : 'Add'} ${seconds.abs()} seconds',
              style: AppText.mono.copyWith(color: c.text, fontSize: 13)),
        );

    return Material(
      color: c.surface,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
          padding: const EdgeInsets.fromLTRB(20, 10, 8, 10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Icon(LucideIcons.timer, size: 18, color: c.text),
              const SizedBox(width: 8),
              Text('Rest', style: AppText.small.copyWith(color: c.muted)),
              const SizedBox(width: 10),
              Text(formatClock(rest.remaining(now)),
                  style: AppText.mono.copyWith(color: c.text, fontSize: 20, fontWeight: FontWeight.w500)),
              const Spacer(),
              adjust('-15', -15),
              adjust('+15', 15),
              TextButton(
                onPressed: timer.stop,
                child: Text('Skip', style: AppText.bodyMedium.copyWith(color: c.text)),
              ),
            ]),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ExcludeSemantics(child: ProgressBar(value: rest.fractionLeft(now), height: 3)),
            ),
          ]),
        ),
      ),
    );
  }
}
