import '../domain/models/workout_set.dart';

/// Where the logging screen reads and writes an exercise's sets: today's
/// sets in progress, or a past workout being edited.
abstract interface class SetLog {
  List<WorkoutSet> getSetsForExercise(String exerciseName);

  void addSet(String exerciseName, WorkoutSet set);

  void updateSet(String exerciseName, WorkoutSet updatedSet);

  void deleteSet(String exerciseName, String setId);
}
