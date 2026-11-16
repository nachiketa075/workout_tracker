import 'package:flutter/foundation.dart';

import '../../../workouts/domain/models/workout_session.dart';
import 'exercise_progress_calculator.dart';

/// Total training volume in one calendar week (Monday–Sunday).
@immutable
class WeeklyVolume {
  const WeeklyVolume({
    required this.weekStart,
    required this.volume,
    required this.workouts,
  });

  /// Monday of the week.
  final DateTime weekStart;
  final double volume;
  final int workouts;
}

/// Strength change of one exercise between its first and latest session in
/// the analysed window, by best estimated one-rep max (Epley).
@immutable
class StrengthGain {
  const StrengthGain({
    required this.exerciseName,
    required this.first1RM,
    required this.latest1RM,
    required this.sessions,
  });

  final String exerciseName;
  final double first1RM;
  final double latest1RM;
  final int sessions;

  double get changePercent => first1RM <= 0
      ? 0
      : (latest1RM - first1RM) / first1RM * 100;
}

/// Training summary for the Progress tab.
@immutable
class TrainingAnalytics {
  const TrainingAnalytics._({
    required this.weeks,
    required this.currentStreak,
    required this.longestStreak,
    required this.workoutsThisWeek,
    required this.workoutsLast30Days,
    required this.volumeLast30Days,
    required this.topGains,
    required this.totalWorkouts,
  });

  /// Builds analytics from completed [sessions] relative to [today].
  ///
  /// [restWeekdays] (1 = Monday … 7 = Sunday) are scheduled rest days: when
  /// nothing was logged on one, it neither breaks nor extends a streak.
  factory TrainingAnalytics.from(
    List<WorkoutSession> sessions, {
    DateTime? today,
    int weekCount = 8,
    int maxGains = 5,
    Set<int> restWeekdays = const {},
  }) {
    final now = today ?? DateTime.now();
    final todayDate = _dateOnly(now);
    final currentWeekStart = _weekStart(todayDate);

    // Weekly volume for the last [weekCount] weeks, oldest first.
    final weeks = <WeeklyVolume>[];
    for (var i = weekCount - 1; i >= 0; i--) {
      final start = DateTime(
        currentWeekStart.year,
        currentWeekStart.month,
        currentWeekStart.day - 7 * i,
      );
      final end = DateTime(start.year, start.month, start.day + 7);
      final inWeek = sessions.where((s) {
        final d = _dateOnly(s.date);
        return !d.isBefore(start) && d.isBefore(end);
      }).toList();
      weeks.add(
        WeeklyVolume(
          weekStart: start,
          volume: inWeek.fold(0, (sum, s) => sum + _volume(s)),
          workouts: inWeek.length,
        ),
      );
    }

    // Streaks of consecutive training days. Scheduled rest days without a
    // session are skipped rather than ending the streak.
    final days = sessions.map((s) => _dateOnly(s.date)).toSet();
    bool isRestDay(DateTime d) => restWeekdays.contains(d.weekday);
    DateTime dayBefore(DateTime d) => DateTime(d.year, d.month, d.day - 1);
    final earliest = days.isEmpty
        ? todayDate
        : days.reduce((a, b) => a.isBefore(b) ? a : b);
    var current = 0;
    var cursor = days.contains(todayDate) ? todayDate : dayBefore(todayDate);
    while (!cursor.isBefore(earliest)) {
      if (days.contains(cursor)) {
        current++;
      } else if (!isRestDay(cursor)) {
        break;
      }
      cursor = dayBefore(cursor);
    }
    var longest = 0;
    final sortedDays = days.toList()..sort();
    var run = 0;
    DateTime? previous;
    for (final day in sortedDays) {
      var isNext = previous != null;
      if (previous != null) {
        // Consecutive when every day in between is a scheduled rest day.
        var between =
            DateTime(previous.year, previous.month, previous.day + 1);
        while (between.isBefore(day)) {
          if (!isRestDay(between)) {
            isNext = false;
            break;
          }
          between = DateTime(between.year, between.month, between.day + 1);
        }
      }
      run = isNext ? run + 1 : 1;
      if (run > longest) longest = run;
      previous = day;
    }

    // Last 30 days, including today.
    final from30 =
        DateTime(todayDate.year, todayDate.month, todayDate.day - 29);
    final last30 = sessions
        .where((s) => !_dateOnly(s.date).isBefore(from30))
        .toList();

    // Strength gains across the analysed window.
    final windowStart = weeks.first.weekStart;
    final perExercise = <String, List<(DateTime, double)>>{};
    for (final session in sessions) {
      if (_dateOnly(session.date).isBefore(windowStart)) continue;
      for (final entry in session.exerciseSets.entries) {
        var best = 0.0;
        for (final set in entry.value) {
          final e1rm =
              ExerciseProgressCalculator.estimate1RM(set.weightKg, set.reps);
          if (e1rm > best) best = e1rm;
        }
        if (best > 0) {
          perExercise
              .putIfAbsent(entry.key, () => [])
              .add((session.date, best));
        }
      }
    }
    final gains = <StrengthGain>[];
    perExercise.forEach((name, points) {
      if (points.length < 2) return;
      points.sort((a, b) => a.$1.compareTo(b.$1));
      gains.add(
        StrengthGain(
          exerciseName: name,
          first1RM: points.first.$2,
          latest1RM: points.last.$2,
          sessions: points.length,
        ),
      );
    });
    gains.sort((a, b) => b.changePercent.compareTo(a.changePercent));

    return TrainingAnalytics._(
      weeks: List.unmodifiable(weeks),
      currentStreak: current,
      longestStreak: longest,
      workoutsThisWeek: weeks.last.workouts,
      workoutsLast30Days: last30.length,
      volumeLast30Days: last30.fold(0, (sum, s) => sum + _volume(s)),
      topGains: List.unmodifiable(
        gains.where((g) => g.changePercent > 0).take(maxGains),
      ),
      totalWorkouts: sessions.length,
    );
  }

  /// Weekly volume, oldest week first; the last entry is the current week.
  final List<WeeklyVolume> weeks;

  /// Consecutive training days ending today (or yesterday, if today is not
  /// trained yet).
  final int currentStreak;
  final int longestStreak;
  final int workoutsThisWeek;
  final int workoutsLast30Days;
  final double volumeLast30Days;

  /// Exercises with the largest estimated-1RM increase, best first.
  final List<StrengthGain> topGains;
  final int totalWorkouts;

  bool get isEmpty => totalWorkouts == 0;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _weekStart(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

  static double _volume(WorkoutSession s) => s.exerciseSets.values.fold(
        0,
        (sum, sets) => sum + sets.fold<double>(0, (v, set) => v + set.volume),
      );
}
