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
    this.isRestDay = false,
    this.previousTitles = const [],
    this.orderLabel,
  });

  /// 1-based ISO weekday matching DateTime: 1 = Monday ... 7 = Sunday.
  final int weekday;

  /// Friendly name of the day (e.g. 'Monday', 'Tuesday').
  final String dayName;

  /// Routine title (e.g. 'Back + Forearms', 'Chest + Shoulders').
  final String title;

  /// Predefined list of exercises in exact execution order.
  final List<Exercise> exercises;

  /// Whether this is a recovery day with no compulsory training. Any
  /// exercises listed on a rest day are optional extras.
  final bool isRestDay;

  /// Earlier titles of this routine. Completed sessions are saved under the
  /// title in use at the time, so these keep older history matched.
  final List<String> previousTitles;

  /// Short note on this day's exercise order when it changes from week to
  /// week (e.g. 'Week A – Triceps first'); null when the order is fixed.
  final String? orderLabel;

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
          listEquals(exercises, other.exercises) &&
          isRestDay == other.isRestDay &&
          listEquals(previousTitles, other.previousTitles) &&
          orderLabel == other.orderLabel;

  @override
  int get hashCode => Object.hash(
        weekday,
        dayName,
        title,
        Object.hashAll(exercises),
        isRestDay,
        Object.hashAll(previousTitles),
        orderLabel,
      );

  @override
  String toString() =>
      'DailyWorkout(weekday: $weekday, dayName: $dayName, title: $title, exercises: ${exercises.length})';
}
