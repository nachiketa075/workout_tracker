import '../../../core/persistence/app_data_changes.dart';
import '../domain/models/workout_set.dart';
import 'set_log.dart';

/// In-memory repository for storing and managing workout sets during the
/// session. Changes are reported through [AppDataChanges] so the persistence
/// layer can write them to local storage.
class InMemoryLogRepository implements SetLog {
  InMemoryLogRepository._();
  static final InMemoryLogRepository instance = InMemoryLogRepository._();

  final Map<String, List<WorkoutSet>> _store = {};

  /// Retrieves an unmodifiable list of logged sets for a specific exercise.
  @override
  List<WorkoutSet> getSetsForExercise(String exerciseName) {
    return List.unmodifiable(_store[exerciseName] ?? const []);
  }

  /// Snapshot of every exercise's currently logged sets.
  Map<String, List<WorkoutSet>> getAllSets() => {
        for (final entry in _store.entries)
          if (entry.value.isNotEmpty) entry.key: List.unmodifiable(entry.value),
      };

  /// Appends a new set to the exercise's log.
  @override
  void addSet(String exerciseName, WorkoutSet set) {
    final list = _store.putIfAbsent(exerciseName, () => []);
    list.add(set);
    AppDataChanges.notify();
  }

  /// Updates an existing set for an exercise.
  @override
  void updateSet(String exerciseName, WorkoutSet updatedSet) {
    final list = _store[exerciseName];
    if (list != null) {
      final index = list.indexWhere((s) => s.id == updatedSet.id);
      if (index != -1) {
        list[index] = updatedSet;
        AppDataChanges.notify();
      }
    }
  }

  /// Deletes a set by its ID.
  @override
  void deleteSet(String exerciseName, String setId) {
    final list = _store[exerciseName];
    if (list != null) {
      list.removeWhere((s) => s.id == setId);
      AppDataChanges.notify();
    }
  }

  /// Clears all in-memory data (used in tests or fresh resets).
  void clear() {
    _store.clear();
    AppDataChanges.notify();
  }
}
