import 'package:flutter/foundation.dart';

import '../../../logging/data/set_log.dart';
import '../../../logging/domain/models/exercise_equipment.dart';
import '../../../logging/domain/models/workout_set.dart';
import '../models/workout_session.dart';

/// Working copy of a completed workout while it is being edited. Changes
/// stay here until the session from [buildSession] is saved, so an edit can
/// be cancelled without touching the saved workout.
class SessionEditor extends ChangeNotifier implements SetLog {
  SessionEditor(this.original) {
    for (final entry in original.exerciseSets.entries) {
      _sets
          .putIfAbsent(ExerciseEquipment.exerciseNameOf(entry.key), () => [])
          .addAll(entry.value);
    }
  }

  /// How many days back a completed workout can still be edited.
  static const int editableDays = 365;

  /// Whether the workout on [date] can be edited: one of the last
  /// [editableDays] days before today. Today's workout is changed from the
  /// Today tab instead.
  static bool canEdit(DateTime date, {DateTime? now}) {
    final clock = now ?? DateTime.now();
    final today = DateTime(clock.year, clock.month, clock.day);
    final oldest = DateTime(clock.year, clock.month, clock.day - editableDays);
    final day = DateTime(date.year, date.month, date.day);
    return day.isBefore(today) && !day.isBefore(oldest);
  }

  /// The workout as it is saved.
  final WorkoutSession original;

  /// Sets per exercise, keyed by exercise name (as the logging screen uses
  /// them); each set keeps its own equipment.
  final Map<String, List<WorkoutSet>> _sets = {};

  bool _edited = false;

  int get totalSets => _sets.values.fold(0, (sum, sets) => sum + sets.length);

  /// Exercises with at least one set, in the order they were logged.
  List<String> get loggedExercises => [
    for (final entry in _sets.entries)
      if (entry.value.isNotEmpty) entry.key,
  ];

  /// Whether the edited workout differs from the saved one.
  bool get hasChanges =>
      _edited && !_sameSets(buildSession().exerciseSets, original.exerciseSets);

  @override
  List<WorkoutSet> getSetsForExercise(String exerciseName) =>
      List.unmodifiable(_sets[exerciseName] ?? const []);

  @override
  void addSet(String exerciseName, WorkoutSet set) {
    _sets.putIfAbsent(exerciseName, () => []).add(set);
    _changed();
  }

  @override
  void updateSet(String exerciseName, WorkoutSet updatedSet) {
    final list = _sets[exerciseName];
    final index = list?.indexWhere((s) => s.id == updatedSet.id) ?? -1;
    if (index < 0) return;
    list![index] = updatedSet;
    _changed();
  }

  @override
  void deleteSet(String exerciseName, String setId) {
    final list = _sets[exerciseName];
    if (list == null) return;
    final before = list.length;
    list.removeWhere((s) => s.id == setId);
    if (list.length != before) _changed();
  }

  /// The edited workout: same id, date and routine, with sets stored under
  /// each equipment's history name exactly as when a workout is completed.
  WorkoutSession buildSession() {
    final grouped = <String, List<WorkoutSet>>{};
    for (final entry in _sets.entries) {
      for (final set in entry.value) {
        grouped
            .putIfAbsent(
              ExerciseEquipment.historyName(entry.key, set.equipment),
              () => [],
            )
            .add(set);
      }
    }
    return original.copyWith(
      exerciseSets: {
        for (final entry in grouped.entries)
          entry.key: List.unmodifiable(entry.value),
      },
    );
  }

  void _changed() {
    _edited = true;
    notifyListeners();
  }

  static bool _sameSets(
    Map<String, List<WorkoutSet>> a,
    Map<String, List<WorkoutSet>> b,
  ) {
    Map<String, List<WorkoutSet>> nonEmpty(Map<String, List<WorkoutSet>> m) => {
      for (final entry in m.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value,
    };
    final x = nonEmpty(a);
    final y = nonEmpty(b);
    return x.length == y.length &&
        x.entries.every((e) => listEquals(e.value, y[e.key]));
  }
}
