import 'package:flutter/foundation.dart';
import '../../../logging/domain/models/workout_set.dart';

/// Compact summary of one completed session for a single exercise.
@immutable
class ExerciseSessionSnapshot {
  const ExerciseSessionSnapshot({
    required this.sessionId,
    required this.date,
    required this.sets,
    required this.estimated1RM,
    required this.totalVolume,
    required this.maxWeightKg,
    required this.totalReps,
  });

  final String sessionId;
  final DateTime date;
  final List<WorkoutSet> sets;
  final double estimated1RM;
  final double totalVolume;
  final double maxWeightKg;
  final int totalReps;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Short calendar date label used along chart X-axis & tooltips (e.g. `Nov 10`).
  String get shortDateLabel => '${_months[date.month - 1]} ${date.day}';
}

/// A real recorded data point for a specific set number within a session.
@immutable
class SetProgressPoint {
  const SetProgressPoint({
    required this.sessionIndex,
    required this.sessionDate,
    required this.shortDateLabel,
    required this.setNumber,
    required this.workoutSet,
  });

  final int sessionIndex;
  final DateTime sessionDate;
  final String shortDateLabel;
  final int setNumber;
  final WorkoutSet workoutSet;

  double get weightKg => workoutSet.weightKg;
  int get reps => workoutSet.reps;

  static String formatWeight(double weight) =>
      weight == weight.roundToDouble() ? weight.toInt().toString() : weight.toString();

  /// Formatted tooltip performance line (e.g. `60 kg × 8 reps`).
  String get formattedPerformance =>
      '${formatWeight(weightKg)} kg × $reps ${reps == 1 ? 'rep' : 'reps'}';
}

/// Set-by-set progression series across displayed sessions.
///
/// Entries in [pointsBySession] are nullable: `null` represents a session where
/// this set number was not performed (never substituted with fake zero values).
@immutable
class SetProgressSeries {
  const SetProgressSeries({
    required this.setNumber,
    required this.pointsBySession,
  });

  final int setNumber;
  final List<SetProgressPoint?> pointsBySession;

  String get label => 'Set $setNumber';

  bool get hasAnyPoint => pointsBySession.any((p) => p != null);
}

/// Computed metrics comparing the oldest and latest available sessions in the
/// displayed progression window.
@immutable
class ExerciseProgressSummaryData {
  const ExerciseProgressSummaryData({
    required this.strengthChangePercent,
    required this.volumeChangePercent,
    required this.weightChangePercent,
    required this.repChangePercent,
    required this.bestWeightKg,
    required this.bestSet,
  });

  /// Null when fewer than 2 sessions exist or oldest baseline 1RM is 0.
  final double? strengthChangePercent;

  /// Null when fewer than 2 sessions exist or oldest baseline volume is 0.
  final double? volumeChangePercent;

  /// Null when fewer than 2 sessions exist or oldest baseline weight is 0.
  final double? weightChangePercent;

  /// Null when fewer than 2 sessions exist or oldest baseline reps is 0.
  final double? repChangePercent;

  /// Highest recorded weight across displayed sessions (null if none recorded).
  final double? bestWeightKg;

  /// Best single set by estimated 1RM across displayed sessions.
  final WorkoutSet? bestSet;

  bool get hasTrendComparison =>
      strengthChangePercent != null ||
      volumeChangePercent != null ||
      weightChangePercent != null ||
      repChangePercent != null;
}

/// Full chart + summary payload computed for one exercise.
@immutable
class ExerciseProgressData {
  const ExerciseProgressData({
    required this.exerciseName,
    required this.sessions,
    required this.series,
    required this.summary,
  });

  final String exerciseName;
  final List<ExerciseSessionSnapshot> sessions;
  final List<SetProgressSeries> series;
  final ExerciseProgressSummaryData summary;

  bool get isEmpty => sessions.isEmpty;
  bool get hasEnoughHistoryForTrends => sessions.length >= 2;
}
