import '../domain/models/exercise.dart';

/// The plan's sets and reps for [exercise], as shown on the Today tab and in
/// the Guide: '3 Sets × 6–10 Reps', or '3 Sets × 30 sec' for a timed
/// exercise, whose reps are already a hold time. Optional exercises are
/// marked as a suggestion ('Suggested: 1 Set × 10–15 Reps').
///
/// Empty when the plan prescribes no sets and reps.
String prescriptionLabel(Exercise exercise) {
  if (!exercise.hasPrescription) return '';
  final sets = exercise.sets!;
  final reps =
      exercise.isTimed ? exercise.reps! : '${exercise.reps} Reps';
  final label = '$sets ${sets == 1 ? 'Set' : 'Sets'} × $reps';
  return exercise.isOptional ? 'Suggested: $label' : label;
}
