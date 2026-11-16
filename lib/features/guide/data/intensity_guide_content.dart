import 'package:flutter/foundation.dart';

import '../../workouts/domain/models/exercise_intensity.dart';

/// How to train at one intensity level.
@immutable
class IntensityGuideInfo {
  const IntensityGuideInfo({
    required this.intensity,
    required this.suggestedReps,
    required this.rest,
    required this.purpose,
    required this.instructions,
  });

  final ExerciseIntensity intensity;
  final String suggestedReps;
  final String rest;
  final List<String> purpose;
  final List<String> instructions;
}

/// Explanations for the Heavy / Moderate / Light categories. Which exercises
/// belong to each comes from the workout plan, not from this file.
abstract final class IntensityGuide {
  static const String disclaimer =
      'Heavy, Moderate and Light are practical programming categories, not '
      'universal physiological rules. Each exercise in your plan has its '
      'intensity set according to its purpose, not only its rep range, so an '
      'exercise can sit slightly outside the suggested rep range for its '
      'category.';

  static const List<IntensityGuideInfo> levels = [
    IntensityGuideInfo(
      intensity: ExerciseIntensity.heavy,
      suggestedReps: '5–8 reps',
      rest: 'About 2–3 minutes',
      purpose: [
        'Strength development.',
        'High mechanical tension.',
        'Controlled heavy compound movements.',
      ],
      instructions: [
        'Use challenging but technically controlled loads.',
        'Keep about 1–3 reps in reserve.',
        'Never sacrifice technique to lift more weight.',
        'Deadlifts go heavy only after medical clearance.',
      ],
    ),
    IntensityGuideInfo(
      intensity: ExerciseIntensity.moderate,
      suggestedReps: '8–12 reps',
      rest: 'About 90–120 seconds',
      purpose: [
        'Muscle development.',
        'Controlled progressive overload.',
        'Balanced strength and hypertrophy work.',
      ],
      instructions: [
        'Use a challenging weight that still allows correct technique.',
        'Keep about 1–3 reps in reserve.',
      ],
    ),
    IntensityGuideInfo(
      intensity: ExerciseIntensity.light,
      suggestedReps: '12–20 reps',
      rest: 'About 60–90 seconds',
      purpose: [
        'Isolation exercises.',
        'Controlled muscle contraction.',
        'Technique and muscle awareness.',
      ],
      instructions: [
        'Use a lighter load.',
        'Control both the lifting and the lowering.',
        'Avoid swinging.',
      ],
    ),
  ];
}
