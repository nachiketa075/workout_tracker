import '../domain/models/workout_set.dart';

/// Pure in-memory repository for storing and managing workout sets during the session.
/// No backend, database, or persistent storage.
class InMemoryLogRepository {
  InMemoryLogRepository._();
  static final InMemoryLogRepository instance = InMemoryLogRepository._();

  final Map<String, List<WorkoutSet>> _store = {};

  /// Retrieves an unmodifiable list of logged sets for a specific exercise.
  List<WorkoutSet> getSetsForExercise(String exerciseName) {
    return List.unmodifiable(_store[exerciseName] ?? const []);
  }

  /// Appends a new set to the exercise's log.
  void addSet(String exerciseName, WorkoutSet set) {
    final list = _store.putIfAbsent(exerciseName, () => []);
    list.add(set);
  }

  /// Updates an existing set for an exercise.
  void updateSet(String exerciseName, WorkoutSet updatedSet) {
    final list = _store[exerciseName];
    if (list != null) {
      final index = list.indexWhere((s) => s.id == updatedSet.id);
      if (index != -1) {
        list[index] = updatedSet;
      }
    }
  }

  /// Deletes a set by its ID.
  void deleteSet(String exerciseName, String setId) {
    final list = _store[exerciseName];
    if (list != null) {
      list.removeWhere((s) => s.id == setId);
    }
  }

  /// Clears all in-memory data (used in tests or fresh resets).
  void clear() {
    _store.clear();
  }
}
