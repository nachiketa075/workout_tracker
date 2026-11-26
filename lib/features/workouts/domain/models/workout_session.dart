import 'package:flutter/foundation.dart';
import '../../../logging/domain/models/workout_set.dart';

/// Immutable record of sets completed for a single exercise inside a session.
@immutable
class WorkoutExerciseRecord {
  const WorkoutExerciseRecord({
    required this.exerciseName,
    required this.sets,
  });

  final String exerciseName;
  final List<WorkoutSet> sets;

  /// Canonical lowercase identifier for matching exercise records cleanly.
  String get exerciseId => exerciseName.trim().toLowerCase();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkoutExerciseRecord &&
          runtimeType == other.runtimeType &&
          exerciseName == other.exerciseName &&
          listEquals(sets, other.sets);

  @override
  int get hashCode => Object.hash(exerciseName, Object.hashAll(sets));
}

/// Sliding three-session comparison window for the same scheduled workout day.
@immutable
class SessionHistoryWindow {
  const SessionHistoryWindow({
    this.current,
    this.previous,
    this.twoSessionsAgo,
  });

  final WorkoutSession? current;
  final WorkoutSession? previous;
  final WorkoutSession? twoSessionsAgo;
}

/// Immutable domain model representing a completed workout session on a specific date.
///
/// Contains the workout routine name, scheduled weekday, day identifier, and
/// all logged exercise records.
@immutable
class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.date,
    required this.weekday,
    required this.workoutName,
    required this.exerciseSets,
    String? customDayIdentifier,
  }) : _workoutDayIdentifier = customDayIdentifier;

  /// Creates a [WorkoutSession] directly from structured [WorkoutExerciseRecord]s.
  factory WorkoutSession.fromExerciseRecords({
    required String id,
    required DateTime date,
    required int weekday,
    required String workoutName,
    required List<WorkoutExerciseRecord> exerciseRecords,
    String? customDayIdentifier,
  }) {
    final mapped = <String, List<WorkoutSet>>{
      for (final record in exerciseRecords)
        record.exerciseName: List.unmodifiable(record.sets),
    };
    return WorkoutSession(
      id: id,
      date: date,
      weekday: weekday,
      workoutName: workoutName,
      exerciseSets: mapped,
      customDayIdentifier: customDayIdentifier,
    );
  }

  /// Unique session identifier.
  final String id;

  /// Calendar date when the session occurred.
  final DateTime date;

  /// ISO weekday (1 = Monday, 7 = Sunday).
  final int weekday;

  /// Title of the scheduled workout routine (e.g. 'Back + Forearms').
  final String workoutName;

  /// Map of exercise name to list of completed sets.
  final Map<String, List<WorkoutSet>> exerciseSets;

  final String? _workoutDayIdentifier;

  /// Stable identifier distinguishing both scheduled weekday and split name
  /// (e.g. Monday 'Back + Forearms' vs Friday 'Back + Rear Delts').
  String get workoutDayIdentifier =>
      _workoutDayIdentifier ??
      buildDayIdentifier(weekday: weekday, workoutName: workoutName);

  /// Structured list of exercise records performed in this session.
  List<WorkoutExerciseRecord> get exerciseRecords => List.unmodifiable(
        exerciseSets.entries.map(
          (entry) => WorkoutExerciseRecord(
            exerciseName: entry.key,
            sets: List.unmodifiable(entry.value),
          ),
        ),
      );

  /// List of exercises that were performed during this session.
  List<String> get exercises => exerciseSets.keys.toList();

  /// Total count of completed sets across all exercises in this session.
  int get totalSets =>
      exerciseSets.values.fold(0, (sum, sets) => sum + sets.length);

  /// IDs of every set in this session.
  Set<String> get setIds => {
        for (final sets in exerciseSets.values)
          for (final set in sets) set.id,
      };

  /// Retrieves logged sets for a specific exercise in this session.
  List<WorkoutSet> getSetsForExercise(String exerciseName) =>
      List.unmodifiable(exerciseSets[exerciseName] ?? const []);

  /// Checks if an exercise has any recorded sets in this session.
  bool hasExercise(String exerciseName) =>
      (exerciseSets[exerciseName]?.isNotEmpty ?? false);

  /// Serializes this session (including all sets) for local storage.
  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'weekday': weekday,
        'workoutName': workoutName,
        'dayIdentifier': workoutDayIdentifier,
        'exerciseSets': {
          for (final entry in exerciseSets.entries)
            entry.key: [for (final set in entry.value) set.toJson()],
        },
      };

  /// Restores a session previously stored with [toJson].
  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final rawSets = json['exerciseSets'] as Map<String, dynamic>? ?? const {};
    return WorkoutSession(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      weekday: (json['weekday'] as num).toInt(),
      workoutName: json['workoutName'] as String,
      customDayIdentifier: json['dayIdentifier'] as String?,
      exerciseSets: {
        for (final entry in rawSets.entries)
          entry.key: List.unmodifiable(
            (entry.value as List)
                .map((s) => WorkoutSet.fromJson(s as Map<String, dynamic>)),
          ),
      },
    );
  }

  /// Session id used when a workout scheduled on [weekday] is completed on
  /// [date] (e.g. `session-2026-11-12-4`).
  static String sessionIdFor(DateTime date, int weekday) =>
      'session-${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}-$weekday';

  static String buildDayIdentifier({
    required int weekday,
    required String workoutName,
  }) =>
      'weekday_${weekday}_${workoutName.trim().toLowerCase()}';

  WorkoutSession copyWith({
    String? id,
    DateTime? date,
    int? weekday,
    String? workoutName,
    Map<String, List<WorkoutSet>>? exerciseSets,
    String? workoutDayIdentifier,
  }) {
    return WorkoutSession(
      id: id ?? this.id,
      date: date ?? this.date,
      weekday: weekday ?? this.weekday,
      workoutName: workoutName ?? this.workoutName,
      exerciseSets: exerciseSets ?? this.exerciseSets,
      customDayIdentifier: workoutDayIdentifier ?? _workoutDayIdentifier,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkoutSession &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          date.year == other.date.year &&
          date.month == other.date.month &&
          date.day == other.date.day &&
          weekday == other.weekday &&
          workoutName == other.workoutName &&
          workoutDayIdentifier == other.workoutDayIdentifier &&
          mapEquals(exerciseSets, other.exerciseSets);

  @override
  int get hashCode => Object.hash(
        id,
        date.year,
        date.month,
        date.day,
        weekday,
        workoutName,
        workoutDayIdentifier,
      );

  @override
  String toString() =>
      'WorkoutSession(id: $id, date: $date, weekday: $weekday, workout: $workoutName, exercises: ${exerciseSets.length})';
}
