import 'package:flutter/foundation.dart';

import '../../../core/persistence/app_data_changes.dart';
import '../domain/models/workout_set.dart';
import 'set_log.dart';

/// Sets still being logged when their day ended, with the day they were
/// logged on.
@immutable
class LeftoverDraftSets {
  const LeftoverDraftSets({required this.day, required this.sets});

  /// The day the sets were logged on.
  final DateTime day;

  /// The sets, per exercise name.
  final Map<String, List<WorkoutSet>> sets;
}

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

  /// Removes and returns the sets logged on a day before [today], grouped by
  /// that day (oldest first), as read from each set's [WorkoutSet.loggedAt].
  ///
  /// Sets stay here until the workout is completed, so they can be changed
  /// all day, survive a restart and be added to after completing. Once their
  /// day is over they are no longer today's work. Sets logged today, and
  /// sets whose logging day is unknown, stay.
  List<LeftoverDraftSets> takeSetsLoggedBefore(DateTime today) {
    final start = DateTime(today.year, today.month, today.day);
    final byDay = <DateTime, Map<String, List<WorkoutSet>>>{};
    for (final entry in _store.entries) {
      final kept = <WorkoutSet>[];
      for (final set in entry.value) {
        final at = set.loggedAt;
        if (at == null || !at.isBefore(start)) {
          kept.add(set);
          continue;
        }
        byDay
            .putIfAbsent(DateTime(at.year, at.month, at.day), () => {})
            .putIfAbsent(entry.key, () => [])
            .add(set);
      }
      entry.value
        ..clear()
        ..addAll(kept);
    }
    if (byDay.isEmpty) return const [];
    AppDataChanges.notify();
    final days = byDay.keys.toList()..sort();
    return [
      for (final day in days) LeftoverDraftSets(day: day, sets: byDay[day]!),
    ];
  }

  /// Removes the sets with these IDs, e.g. those of a deleted workout, so
  /// they are not shown or saved again.
  void removeSets(Set<String> setIds) {
    if (setIds.isEmpty) return;
    var removed = false;
    for (final list in _store.values) {
      final before = list.length;
      list.removeWhere((s) => setIds.contains(s.id));
      removed = removed || list.length != before;
    }
    if (removed) AppDataChanges.notify();
  }

  /// Clears all in-memory data (used in tests or fresh resets).
  void clear() {
    _store.clear();
    AppDataChanges.notify();
  }
}
