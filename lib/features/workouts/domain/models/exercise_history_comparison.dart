import 'package:flutter/foundation.dart';
import '../../../logging/domain/models/workout_set.dart';
import 'progression_suggestion.dart';

/// Holds compared historical performance for an exercise across the previous 2 sessions
/// along with the derived progression suggestion.
@immutable
class ExerciseHistoryComparison {
  const ExerciseHistoryComparison({
    required this.exerciseName,
    this.lastSessionSets,
    this.lastSessionDate,
    this.secondLastSessionSets,
    this.secondLastSessionDate,
    required this.suggestion,
  });

  final String exerciseName;
  final List<WorkoutSet>? lastSessionSets;
  final DateTime? lastSessionDate;
  final List<WorkoutSet>? secondLastSessionSets;
  final DateTime? secondLastSessionDate;
  final ProgressionSuggestion suggestion;

  bool get hasLastSession =>
      lastSessionSets != null && lastSessionSets!.isNotEmpty;

  bool get hasSecondLastSession =>
      secondLastSessionSets != null && secondLastSessionSets!.isNotEmpty;

  /// Human-readable summary for the last session (e.g. '20 kg × 10 × 3 sets').
  String get lastSessionSummary => formatSets(lastSessionSets);

  /// Human-readable summary for 2 sessions ago.
  String get secondLastSessionSummary => formatSets(secondLastSessionSets);

  /// Formats a list of sets into a compact, gym-readable summary string.
  /// Handles varied weights and reps without crashing.
  static String formatSets(List<WorkoutSet>? sets) {
    if (sets == null || sets.isEmpty) {
      return 'No data';
    }

    final count = sets.length;
    final first = sets.first;
    final allSameWeight =
        sets.every((s) => (s.weightKg - first.weightKg).abs() < 0.01);
    final allSameReps = sets.every((s) => s.reps == first.reps);

    String formatWeight(double w) =>
        w % 1 == 0 ? '${w.toInt()} kg' : '$w kg';

    if (allSameWeight && allSameReps) {
      final weightStr = formatWeight(first.weightKg);
      if (count == 1) {
        return '$weightStr × ${first.reps} (1 set)';
      }
      return '$weightStr × ${first.reps} × $count sets';
    }

    // Varied weights or reps: show max/top set and count
    final maxWeight =
        sets.map((s) => s.weightKg).reduce((a, b) => a > b ? a : b);
    final maxReps = sets.map((s) => s.reps).reduce((a, b) => a > b ? a : b);
    final minReps = sets.map((s) => s.reps).reduce((a, b) => a < b ? a : b);

    final repsStr = minReps == maxReps ? '$maxReps' : '$minReps–$maxReps';
    return '${formatWeight(maxWeight)} × $repsStr ($count sets)';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExerciseHistoryComparison &&
          runtimeType == other.runtimeType &&
          exerciseName == other.exerciseName &&
          listEquals(lastSessionSets, other.lastSessionSets) &&
          listEquals(secondLastSessionSets, other.secondLastSessionSets) &&
          suggestion == other.suggestion;

  @override
  int get hashCode => Object.hash(
        exerciseName,
        lastSessionSets?.length,
        secondLastSessionSets?.length,
        suggestion,
      );

  @override
  String toString() =>
      'ExerciseHistoryComparison($exerciseName, last: $lastSessionSummary, 2ago: $secondLastSessionSummary, $suggestion)';
}
