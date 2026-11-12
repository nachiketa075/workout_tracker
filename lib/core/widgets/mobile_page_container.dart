import 'package:flutter/material.dart';

/// Standard mobile SafeArea wrapper that keeps all screen content aligned to
/// natural phone widths without desktop-centered shrinking or giant side gaps.
class MobilePageContainer extends StatelessWidget {
  const MobilePageContainer({
    super.key,
    required this.child,
    this.useSafeArea = true,
    this.safeAreaBottom = false,
  });

  final Widget child;
  final bool useSafeArea;
  final bool safeAreaBottom;

  @override
  Widget build(BuildContext context) {
    final fullWidth = SizedBox(
      width: double.infinity,
      child: child,
    );

    if (!useSafeArea) {
      return fullWidth;
    }

    return SafeArea(
      bottom: safeAreaBottom,
      child: fullWidth,
    );
  }
}
