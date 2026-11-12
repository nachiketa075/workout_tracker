import 'package:flutter/foundation.dart';
import 'exercise.dart';

/// Immutable model representing a scheduled daily workout routine.
@immutable
class DailyWorkout {
  const DailyWorkout({
    required this.weekday,
    required this.dayName,
    required this.title,
    required this.exercises,
  });

  /// 1-based ISO weekday matching DateTime: 1 = Monday ... 7 = Sunday.
  final int weekday;

  /// Friendly name of the day (e.g. 'Monday', 'Tuesday').
  final String dayName;

  /// Routine title (e.g. 'Back + Forearms', 'Chest + Shoulders').
  final String title;

  /// Predefined list of exercises in exact execution order.
  final List<Exercise> exercises;

  /// Number of exercises in this routine.
  int get exerciseCount => exercises.length;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyWorkout &&
          runtimeType == other.runtimeType &&
          weekday == other.weekday &&
          dayName == other.dayName &&
          title == other.title &&
          listEquals(exercises, other.exercises);

  @override
  int get hashCode => Object.hash(weekday, dayName, title, Object.hashAll(exercises));

  @override
  String toString() =>
      'DailyWorkout(weekday: $weekday, dayName: $dayName, title: $title, exercises: ${exercises.length})';
}
