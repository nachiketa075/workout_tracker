import 'dart:math' as math;
import '../../../logging/domain/models/workout_set.dart';
import '../../../workouts/data/workout_session_repository.dart';
import '../../../workouts/domain/models/workout_session.dart';
import '../models/exercise_progress_data.dart';

/// Pure calculator computing chronological exercise progression across the latest
/// completed sessions (up to 4) with set-by-set tracking and safe trend metrics.
class ExerciseProgressCalculator {
  const ExerciseProgressCalculator();

  static const ExerciseProgressCalculator instance =
      ExerciseProgressCalculator();

  /// Computes Epley estimated 1RM from weight and repetitions.
  /// Returns 0 for invalid/non-positive inputs.
  static double estimate1RM(double weightKg, int reps) {
    if (weightKg <= 0 || reps <= 0) return 0.0;
    if (reps == 1) return weightKg;
    return weightKg * (1.0 + (reps / 30.0));
  }

  /// Calculates percentage change safely, returning `null` when baseline is
  /// unavailable (`<= 0`).
  static double? safePercentChange({
    required double oldestValue,
    required double latestValue,
  }) {
    if (oldestValue <= 0) return null;
    return ((latestValue - oldestValue) / oldestValue) * 100.0;
  }

  /// Formats percentage delta cleanly (e.g. `+12.5%`, `-5.2%`, `0.0%`, or `--`).
  static String formatPercent(double? percent) {
    if (percent == null) return '--';
    if (percent.abs() < 0.05) return '0.0%';
    final sign = percent > 0 ? '+' : '';
    return '$sign${percent.toStringAsFixed(1)}%';
  }

  /// Builds progression data from all sessions stored in [sessionRepository].
  ExerciseProgressData calculateFromRepository({
    required String exerciseName,
    required WorkoutSessionRepository sessionRepository,
    int maxSessions = 4,
  }) {
    return calculateFromSessions(
      exerciseName: exerciseName,
      allSessions: sessionRepository.getAllSessions(),
      maxSessions: maxSessions,
    );
  }

  /// Builds progression data from an arbitrary list of [WorkoutSession]s.
  ///
  /// - Filters only sessions that recorded at least one set for [exerciseName].
  /// - Orders sessions chronologically (oldest -> newest).
  /// - Selects up to the latest [maxSessions] (default 4) without fabricating missing sessions.
  /// - Preserves real set numbers (`Set 1..N`) without inserting fake `0` points.
  ExerciseProgressData calculateFromSessions({
    required String exerciseName,
    required List<WorkoutSession> allSessions,
    int maxSessions = 4,
  }) {
    final targetId = exerciseName.trim().toLowerCase();

    final matching = <_MatchedSessionSets>[];
    for (final session in allSessions) {
      for (final record in session.exerciseRecords) {
        if (record.exerciseId == targetId && record.sets.isNotEmpty) {
          matching.add(
            _MatchedSessionSets(
              session: session,
              sets: List<WorkoutSet>.from(record.sets),
            ),
          );
          break;
        }
      }
    }

    // Order chronologically (oldest -> newest)
    matching.sort((a, b) => a.session.date.compareTo(b.session.date));

    // Keep only the latest `maxSessions` sessions
    final selected = matching.length > maxSessions
        ? matching.sublist(matching.length - maxSessions)
        : matching;

    final snapshots = selected.map((entry) {
      final sets = entry.sets;
      double best1RM = 0.0;
      double totalVolume = 0.0;
      double maxWeight = 0.0;
      int totalReps = 0;

      for (final set in sets) {
        best1RM = math.max(best1RM, estimate1RM(set.weightKg, set.reps));
        totalVolume += set.volume;
        maxWeight = math.max(maxWeight, set.weightKg);
        totalReps += set.reps;
      }

      return ExerciseSessionSnapshot(
        sessionId: entry.session.id,
        date: entry.session.date,
        sets: List.unmodifiable(sets),
        estimated1RM: best1RM,
        totalVolume: totalVolume,
        maxWeightKg: maxWeight,
        totalReps: totalReps,
      );
    }).toList();

    final maxSetCount = snapshots.fold<int>(
      0,
      (prevMax, s) => math.max(prevMax, s.sets.length),
    );

    final series = <SetProgressSeries>[];
    for (var setIdx = 0; setIdx < maxSetCount; setIdx++) {
      final setNumber = setIdx + 1;
      final pointsBySession = <SetProgressPoint?>[];

      for (var sessionIdx = 0; sessionIdx < snapshots.length; sessionIdx++) {
        final snapshot = snapshots[sessionIdx];
        if (setIdx < snapshot.sets.length) {
          pointsBySession.add(
            SetProgressPoint(
              sessionIndex: sessionIdx,
              sessionDate: snapshot.date,
              shortDateLabel: snapshot.shortDateLabel,
              setNumber: setNumber,
              workoutSet: snapshot.sets[setIdx],
            ),
          );
        } else {
          pointsBySession.add(null);
        }
      }

      series.add(
        SetProgressSeries(
          setNumber: setNumber,
          pointsBySession: List.unmodifiable(pointsBySession),
        ),
      );
    }

    final summary = _computeSummary(snapshots);

    return ExerciseProgressData(
      exerciseName: exerciseName,
      sessions: List.unmodifiable(snapshots),
      series: List.unmodifiable(series),
      summary: summary,
    );
  }

  ExerciseProgressSummaryData _computeSummary(
    List<ExerciseSessionSnapshot> snapshots,
  ) {
    if (snapshots.isEmpty) {
      return const ExerciseProgressSummaryData(
        strengthChangePercent: null,
        volumeChangePercent: null,
        weightChangePercent: null,
        repChangePercent: null,
        bestWeightKg: null,
        bestSet: null,
      );
    }

    double? bestWeightKg;
    WorkoutSet? bestSet;
    double bestSet1RM = -1.0;

    for (final snapshot in snapshots) {
      for (final set in snapshot.sets) {
        if (bestWeightKg == null || set.weightKg > bestWeightKg) {
          bestWeightKg = set.weightKg;
        }
        final set1RM = estimate1RM(set.weightKg, set.reps);
        final isBetter = set1RM > bestSet1RM ||
            (set1RM == bestSet1RM &&
                bestSet != null &&
                (set.weightKg > bestSet.weightKg ||
                    (set.weightKg == bestSet.weightKg &&
                        set.reps > bestSet.reps)));
        if (bestSet == null || isBetter) {
          bestSet = set;
          bestSet1RM = set1RM;
        }
      }
    }

    if (snapshots.length < 2) {
      return ExerciseProgressSummaryData(
        strengthChangePercent: null,
        volumeChangePercent: null,
        weightChangePercent: null,
        repChangePercent: null,
        bestWeightKg: bestWeightKg,
        bestSet: bestSet,
      );
    }

    final oldest = snapshots.first;
    final latest = snapshots.last;

    return ExerciseProgressSummaryData(
      strengthChangePercent: safePercentChange(
        oldestValue: oldest.estimated1RM,
        latestValue: latest.estimated1RM,
      ),
      volumeChangePercent: safePercentChange(
        oldestValue: oldest.totalVolume,
        latestValue: latest.totalVolume,
      ),
      weightChangePercent: safePercentChange(
        oldestValue: oldest.maxWeightKg,
        latestValue: latest.maxWeightKg,
      ),
      repChangePercent: safePercentChange(
        oldestValue: oldest.totalReps.toDouble(),
        latestValue: latest.totalReps.toDouble(),
      ),
      bestWeightKg: bestWeightKg,
      bestSet: bestSet,
    );
  }
}

class _MatchedSessionSets {
  const _MatchedSessionSets({
    required this.session,
    required this.sets,
  });

  final WorkoutSession session;
  final List<WorkoutSet> sets;
}
