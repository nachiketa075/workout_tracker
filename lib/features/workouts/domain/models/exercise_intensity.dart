/// Practical training-intensity category prescribed for an exercise.
///
/// Chosen per exercise from its intended training purpose, not derived from
/// the rep range alone.
enum ExerciseIntensity {
  heavy('Heavy'),
  moderate('Moderate'),
  light('Light');

  const ExerciseIntensity(this.label);

  /// Display label (e.g. 'Heavy').
  final String label;
}
