import 'package:flutter/widgets.dart';

/// Fades and slides its child up into place the first time it is built.
///
/// Pass increasing [index] values to items in a list for a staggered
/// entrance. The delay is folded into one animation (no timers), so it is
/// safe in tests and cheap at runtime. Rebuilds do not replay the animation;
/// give the widget a new key to play it again.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 18,
    this.duration = const Duration(milliseconds: 380),
    this.stagger = const Duration(milliseconds: 50),
    this.maxStaggerIndex = 8,
  });

  final Widget child;

  /// Position in a list; each step delays the entrance by [stagger].
  final int index;

  /// Starting vertical offset in logical pixels.
  final double offsetY;
  final Duration duration;
  final Duration stagger;

  /// Items beyond this index share the same (maximum) delay.
  final int maxStaggerIndex;

  @override
  Widget build(BuildContext context) {
    final steps = index.clamp(0, maxStaggerIndex);
    final delay = stagger * steps;
    final total = duration + delay;
    final start = delay.inMicroseconds / total.inMicroseconds;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * offsetY),
          child: child,
        ),
      ),
    );
  }
}
