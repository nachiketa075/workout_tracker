import 'package:flutter/foundation.dart';

import '../../logging/domain/models/workout_set.dart';
import '../../progress/domain/services/exercise_progress_calculator.dart';
import '../../workouts/domain/models/workout_session.dart';

/// A recurring workout routine in history (same weekday and workout name),
/// e.g. every "Tuesday · Chest + Shoulders" session.
@immutable
class WorkoutRoutineGroup {
  const WorkoutRoutineGroup({
    required this.id,
    required this.workoutName,
    required this.weekday,
    required this.sessions,
  });

  /// Stable identifier, equal to [WorkoutSession.workoutDayIdentifier].
  final String id;
  final String workoutName;

  /// ISO weekday (1 = Monday, 7 = Sunday).
  final int weekday;

  /// All completed sessions of this routine, oldest first.
  final List<WorkoutSession> sessions;

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// e.g. `Tuesday · Chest + Shoulders`.
  String get label => '${_weekdays[weekday - 1]} · $workoutName';
}

/// Per-session numbers for one exercise.
@immutable
class ExerciseSessionStats {
  const ExerciseSessionStats({
    required this.sets,
    required this.bestSet,
    required this.totalReps,
    required this.volume,
  });

  factory ExerciseSessionStats.fromSets(List<WorkoutSet> sets) {
    var best = sets.first;
    var bestScore = ExerciseProgressCalculator.estimate1RM(
      best.weightKg,
      best.reps,
    );
    var totalReps = 0;
    var volume = 0.0;
    for (final set in sets) {
      totalReps += set.reps;
      volume += set.volume;
      final score = ExerciseProgressCalculator.estimate1RM(
        set.weightKg,
        set.reps,
      );
      final better =
          score > bestScore ||
          (score == bestScore &&
              (set.weightKg > best.weightKg ||
                  (set.weightKg == best.weightKg && set.reps > best.reps)));
      if (better) {
        best = set;
        bestScore = score;
      }
    }
    return ExerciseSessionStats(
      sets: List.unmodifiable(sets),
      bestSet: best,
      totalReps: totalReps,
      volume: volume,
    );
  }

  final List<WorkoutSet> sets;

  /// Strongest set by estimated 1RM; for bodyweight sets (0 kg), most reps.
  final WorkoutSet bestSet;
  final int totalReps;
  final double volume;

  int get setCount => sets.length;

  /// Number used to measure change between sessions: volume when weight was
  /// used, otherwise total reps (bodyweight exercises like pull-ups).
  double get progressMetric => volume > 0 ? volume : totalReps.toDouble();
}

/// One exercise compared across the selected sessions.
@immutable
class ExerciseComparison {
  const ExerciseComparison({
    required this.exerciseName,
    required this.perSession,
  });

  final String exerciseName;

  /// Aligned with [SessionComparison.sessions]; `null` where the exercise
  /// was not performed in that session.
  final List<ExerciseSessionStats?> perSession;

  /// Change between the first and last session that included the exercise
  /// (volume, or total reps for bodyweight work). `null` with < 2 sessions.
  double? get changePercent {
    final done = perSession.whereType<ExerciseSessionStats>().toList();
    if (done.length < 2) return null;
    return ExerciseProgressCalculator.safePercentChange(
      oldestValue: done.first.progressMetric,
      latestValue: done.last.progressMetric,
    );
  }

  /// Change from the previous session that included the exercise, for the
  /// entry at [index]. `null` if there is no earlier entry to compare with.
  double? changeFromPrevious(int index) {
    final current = perSession[index];
    if (current == null) return null;
    for (var i = index - 1; i >= 0; i--) {
      final previous = perSession[i];
      if (previous != null) {
        return ExerciseProgressCalculator.safePercentChange(
          oldestValue: previous.progressMetric,
          latestValue: current.progressMetric,
        );
      }
    }
    return null;
  }

  /// Most sets performed in any compared session (rows in a set-by-set view).
  int get maxSetCount => perSession.fold<int>(
        0,
        (max, stats) =>
            stats != null && stats.setCount > max ? stats.setCount : max,
      );

  /// The set at [setIndex] in session [sessionIndex], or `null` if that
  /// session skipped the exercise or did fewer sets.
  WorkoutSet? setAt(int sessionIndex, int setIndex) {
    final stats = perSession[sessionIndex];
    if (stats == null || setIndex >= stats.sets.length) return null;
    return stats.sets[setIndex];
  }

  /// Change of set [setIndex] in session [sessionIndex] versus the same set
  /// number in the nearest earlier session that has it. Compares volume
  /// (weight × reps), or reps when both sets are bodyweight (0 kg).
  double? setChangePercent(int sessionIndex, int setIndex) {
    final current = setAt(sessionIndex, setIndex);
    if (current == null) return null;
    for (var i = sessionIndex - 1; i >= 0; i--) {
      final previous = setAt(i, setIndex);
      if (previous == null) continue;
      final byReps = current.weightKg == 0 && previous.weightKg == 0;
      return ExerciseProgressCalculator.safePercentChange(
        oldestValue:
            byReps ? previous.reps.toDouble() : previous.volume,
        latestValue: byReps ? current.reps.toDouble() : current.volume,
      );
    }
    return null;
  }

  /// Whether this exercise is tracked by reps (no weight in any session).
  bool get isBodyweight => perSession.whereType<ExerciseSessionStats>().every(
    (stats) => stats.volume == 0,
  );
}

/// Side-by-side comparison of the latest sessions of one routine.
@immutable
class SessionComparison {
  const SessionComparison({
    required this.group,
    required this.sessions,
    required this.exercises,
  });

  final WorkoutRoutineGroup group;

  /// Compared sessions, oldest first.
  final List<WorkoutSession> sessions;
  final List<ExerciseComparison> exercises;

  /// Total volume per session, aligned with [sessions].
  List<double> get sessionVolumes => [
    for (final session in sessions)
      session.exerciseSets.values.fold<double>(
        0,
        (sum, sets) => sum + sets.fold<double>(0, (v, set) => v + set.volume),
      ),
  ];

  /// Total-volume change from the oldest to the newest compared session.
  double? get volumeChangePercent {
    if (sessions.length < 2) return null;
    final volumes = sessionVolumes;
    return ExerciseProgressCalculator.safePercentChange(
      oldestValue: volumes.first,
      latestValue: volumes.last,
    );
  }
}

/// Builds routine groups and session comparisons from workout history.
abstract final class SessionComparisonService {
  /// Groups [sessions] by routine (weekday + workout name), most recently
  /// trained routine first.
  static List<WorkoutRoutineGroup> groupRoutines(
    List<WorkoutSession> sessions,
  ) {
    final byId = <String, List<WorkoutSession>>{};
    for (final session in sessions) {
      byId.putIfAbsent(session.workoutDayIdentifier, () => []).add(session);
    }
    final groups = [
      for (final entry in byId.entries)
        WorkoutRoutineGroup(
          id: entry.key,
          workoutName: entry.value.first.workoutName,
          weekday: entry.value.first.weekday,
          sessions: List.unmodifiable(
            List<WorkoutSession>.from(entry.value)
              ..sort((a, b) => a.date.compareTo(b.date)),
          ),
        ),
    ];
    groups.sort((a, b) => b.sessions.last.date.compareTo(a.sessions.last.date));
    return List.unmodifiable(groups);
  }

  /// Compares the latest [count] sessions of [group]. When [upTo] is given,
  /// only sessions on or before that date are considered, so a past session
  /// can be compared with the ones before it.
  static SessionComparison compare({
    required WorkoutRoutineGroup group,
    required int count,
    DateTime? upTo,
  }) {
    final eligible = upTo == null
        ? group.sessions
        : group.sessions
              .where((s) => !_dateOnly(s.date).isAfter(_dateOnly(upTo)))
              .toList();
    final take = count.clamp(0, eligible.length);
    final selected = eligible.sublist(eligible.length - take);

    // Exercise order: as performed in the newest session, then any extra
    // exercises from older sessions in the order they first appear.
    final names = <String>[];
    for (final session in selected.reversed) {
      for (final name in session.exerciseSets.keys) {
        if (!names.contains(name)) names.add(name);
      }
    }

    final exercises = [
      for (final name in names)
        ExerciseComparison(
          exerciseName: name,
          perSession: List.unmodifiable([
            for (final session in selected)
              session.hasExercise(name)
                  ? ExerciseSessionStats.fromSets(
                      session.getSetsForExercise(name),
                    )
                  : null,
          ]),
        ),
    ];

    return SessionComparison(
      group: group,
      sessions: List.unmodifiable(selected),
      exercises: List.unmodifiable(exercises),
    );
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
