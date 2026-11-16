import '../../../logging/domain/models/workout_set.dart';
import '../../data/in_memory_workout_session_repository.dart';
import '../models/exercise_history_comparison.dart';
import '../models/progression_suggestion.dart';
import '../models/workout_session.dart';

/// Configurable service providing progressive overload suggestions and
/// historical workout session comparisons.
///
/// Follows evidence-based overload logic: compares the last 2 matching sessions
/// for the exact same routine.
class ProgressionSuggestionService {
  const ProgressionSuggestionService();

  /// Default singleton instance.
  static const ProgressionSuggestionService instance =
      ProgressionSuggestionService();

  /// Evaluates performance across the last two matching sessions to generate a suggestion.
  ProgressionSuggestion evaluateProgression({
    required List<WorkoutSet>? lastSessionSets,
    required List<WorkoutSet>? secondLastSessionSets,
  }) {
    // Case 1: First time doing exercise or no previous history
    if (lastSessionSets == null || lastSessionSets.isEmpty) {
      return ProgressionSuggestion.noData;
    }

    // Case 2: Only one previous session recorded -> maintain (insufficient trend data)
    if (secondLastSessionSets == null || secondLastSessionSets.isEmpty) {
      return ProgressionSuggestion.maintain;
    }

    final maxWeightLast =
        lastSessionSets.map((s) => s.weightKg).reduce((a, b) => a > b ? a : b);
    final maxWeightPrev = secondLastSessionSets
        .map((s) => s.weightKg)
        .reduce((a, b) => a > b ? a : b);

    final totalRepsLast =
        lastSessionSets.fold<int>(0, (sum, s) => sum + s.reps);
    final totalRepsPrev =
        secondLastSessionSets.fold<int>(0, (sum, s) => sum + s.reps);

    final avgRepsLast = totalRepsLast / lastSessionSets.length;
    final avgRepsPrev = totalRepsPrev / secondLastSessionSets.length;

    final hasHardEffortInLast =
        lastSessionSets.any((s) => s.isPredominantlyHard);

    // Significant drop check:
    // - Weight dropped by > 10%
    // - Reps dropped by > 25%
    // - Weight dropped and effort was still Hard
    final weightDroppedSignificantly =
        maxWeightLast < (maxWeightPrev * 0.90) && maxWeightPrev > 0;
    final repsDroppedSignificantly =
        totalRepsLast < (totalRepsPrev * 0.75) && totalRepsPrev > 0;
    final struggledOnLowerWeight =
        maxWeightLast < maxWeightPrev && hasHardEffortInLast;

    if (weightDroppedSignificantly ||
        repsDroppedSignificantly ||
        struggledOnLowerWeight) {
      return ProgressionSuggestion.reduce;
    }

    // Consistently strong performance:
    // - same or higher weight
    // - same or higher reps (avg reps per set)
    // - effort was not Hard (Easy or Medium reserve)
    final weightMaintainedOrIncreased = maxWeightLast >= maxWeightPrev;
    final repsMaintainedOrIncreased = avgRepsLast >= (avgRepsPrev - 0.01);
    final effortWasNotHard = !hasHardEffortInLast;

    if (weightMaintainedOrIncreased &&
        repsMaintainedOrIncreased &&
        effortWasNotHard) {
      return ProgressionSuggestion.increase;
    }

    // Otherwise performance is stable but not enough evidence to increase
    return ProgressionSuggestion.maintain;
  }

  /// Compares exercise performance for an exercise on a given routine date
  /// by querying matching historical sessions from [sessionRepository].
  ///
  /// [workoutNameAliases] are earlier titles of the same routine, so sessions
  /// saved before a rename still count as history.
  ExerciseHistoryComparison compareExerciseHistory({
    required String exerciseName,
    required String workoutName,
    int? weekday,
    required DateTime currentDate,
    required InMemoryWorkoutSessionRepository sessionRepository,
    String? currentSessionId,
    List<String> workoutNameAliases = const [],
  }) {
    final previousSessions = [
      for (final name in [workoutName, ...workoutNameAliases])
        ...sessionRepository.getPreviousSessionsForWorkout(
          workoutName: name,
          weekday: weekday,
          beforeDate: currentDate,
          excludeSessionId: currentSessionId,
          limit: 10, // Scan up to 10 matching sessions to find ones with logged sets
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));

    // Find the last session that has logged sets for this specific exercise
    WorkoutSession? lastSession;
    WorkoutSession? secondLastSession;

    for (final session in previousSessions) {
      if (session.hasExercise(exerciseName)) {
        if (lastSession == null) {
          lastSession = session;
        } else if (secondLastSession == null) {
          secondLastSession = session;
          break;
        }
      }
    }

    final lastSets = lastSession?.getSetsForExercise(exerciseName);
    final secondLastSets = secondLastSession?.getSetsForExercise(exerciseName);

    final suggestion = evaluateProgression(
      lastSessionSets: lastSets,
      secondLastSessionSets: secondLastSets,
    );

    return ExerciseHistoryComparison(
      exerciseName: exerciseName,
      lastSessionSets: lastSets,
      lastSessionDate: lastSession?.date,
      secondLastSessionSets: secondLastSets,
      secondLastSessionDate: secondLastSession?.date,
      suggestion: suggestion,
    );
  }
}
