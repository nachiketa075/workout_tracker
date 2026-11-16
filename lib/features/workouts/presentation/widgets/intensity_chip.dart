import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/models/exercise_intensity.dart';

/// Foreground / background colors for an [ExerciseIntensity] tag, taken from
/// the app's existing semantic palette (follows Light and Black & White modes).
(Color, Color) intensityColors(ExerciseIntensity intensity) {
  switch (intensity) {
    case ExerciseIntensity.heavy:
      return (AppColors.warning, AppColors.warningContainer);
    case ExerciseIntensity.moderate:
      return (AppColors.primary, AppColors.primaryContainer);
    case ExerciseIntensity.light:
      return (AppColors.success, AppColors.successContainer);
  }
}

/// Compact HEAVY / MODERATE / LIGHT tag matching the OPTIONAL tag's size.
class IntensityChip extends StatelessWidget {
  const IntensityChip({super.key, required this.intensity});

  final ExerciseIntensity intensity;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = intensityColors(intensity);
    return StatusChip(
      label: intensity.label.toUpperCase(),
      fontSize: 9.5,
      letterSpacing: 0.5,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      color: fg,
      backgroundColor: bg,
    );
  }
}
