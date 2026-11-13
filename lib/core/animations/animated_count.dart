import 'package:flutter/widgets.dart';

/// Text that counts up to [value] when first shown and animates smoothly
/// whenever [value] changes.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.textAlign,
    this.duration = const Duration(milliseconds: 900),
  });

  final double value;

  /// Formats the in-between value for display (e.g. rounding, units).
  final String Function(double value) format;
  final TextStyle? style;
  final TextAlign? textAlign;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        // Land exactly on the final value so the last frame is precise.
        format(v == value ? value : v),
        style: style,
        textAlign: textAlign,
      ),
    );
  }
}
