import '../../../logging/domain/models/workout_set.dart';
import '../../../workouts/data/workout_session_repository.dart';
import '../../../workouts/domain/models/workout_session.dart';
import '../../data/achievement_repository.dart';
import '../models/achievement.dart';

/// Service that detects Personal Records (Weight PR, Rep PR, Volume PR) when a
/// workout session is completed and appends new milestones to history.
class PersonalRecordService {
  const PersonalRecordService();

  static const PersonalRecordService instance = PersonalRecordService();

  /// Evaluates [completedSession] against prior saved sessions in
  /// [sessionRepository], appends any newly achieved PRs into
  /// [achievementRepository] without modifying older PRs, and returns only
  /// the newly added [Achievement]s from this evaluation.
  List<Achievement> evaluateAndRecordSessionPRs({
    required WorkoutSession completedSession,
    required WorkoutSessionRepository sessionRepository,
    required AchievementRepository achievementRepository,
  }) {
    final existingBefore =
        achievementRepository.getAchievementsForSession(completedSession.id);

    final priorSessions = sessionRepository
        .getAllSessions()
        .where(
          (s) =>
              s.id != completedSession.id &&
              !_dateOnly(s.date).isAfter(_dateOnly(completedSession.date)),
        )
        .toList();

    final detected = detectPRsForSession(
      completedSession: completedSession,
      priorSessions: priorSessions,
    );

    final newlyAdded = <Achievement>[];
    for (final pr in detected) {
      final duplicate = existingBefore.any(
        (existing) =>
            existing.exerciseId == pr.exerciseId &&
            existing.type == pr.type &&
            existing.weightKg == pr.weightKg &&
            existing.reps == pr.reps,
      );
      if (!duplicate) {
        achievementRepository.addAchievement(pr);
        newlyAdded.add(pr);
      }
    }

    return List.unmodifiable(newlyAdded);
  }

  /// Works out again the records of every workout on or after [from]. Used
  /// after a past workout is edited, because its sets were also the
  /// baseline that later workouts were compared with.
  void recalculateFrom({
    required DateTime from,
    required WorkoutSessionRepository sessionRepository,
    required AchievementRepository achievementRepository,
  }) {
    final fromDay = _dateOnly(from);
    final affected = sessionRepository
        .getAllSessions()
        .where((s) => !_dateOnly(s.date).isBefore(fromDay))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    for (final session in affected) {
      achievementRepository.removeAchievementsForSession(session.id);
    }
    for (final session in affected) {
      evaluateAndRecordSessionPRs(
        completedSession: session,
        sessionRepository: sessionRepository,
        achievementRepository: achievementRepository,
      );
    }
  }

  /// Pure detection method returning all Personal Records beaten in
  /// [completedSession] compared strictly against [priorSessions].
  List<Achievement> detectPRsForSession({
    required WorkoutSession completedSession,
    required List<WorkoutSession> priorSessions,
  }) {
    final results = <Achievement>[];
    final sessionDateOnly = _dateOnly(completedSession.date);

    for (final record in completedSession.exerciseRecords) {
      final currentSets =
          record.sets.where((s) => s.weightKg > 0 && s.reps > 0).toList();
      if (currentSets.isEmpty) continue;

      final priorSets = <WorkoutSet>[];
      for (final priorSession in priorSessions) {
        if (priorSession.id == completedSession.id) continue;
        for (final priorRecord in priorSession.exerciseRecords) {
          if (priorRecord.exerciseId == record.exerciseId) {
            priorSets.addAll(
              priorRecord.sets.where((s) => s.weightKg > 0 && s.reps > 0),
            );
          }
        }
      }

      // First recorded workout for this exercise sets the initial baseline.
      if (priorSets.isEmpty) continue;

      final exerciseId = Achievement.canonicalExerciseId(record.exerciseName);

      // 1. Weight PR: highest weight lifted across prior sets.
      final prevBestWeightSet = _maxWeightSet(priorSets);
      final currentBestWeightSet = _maxWeightSet(currentSets);
      WorkoutSet? weightPrWinner;

      if (currentBestWeightSet.weightKg > prevBestWeightSet.weightKg) {
        weightPrWinner = currentBestWeightSet;
        results.add(
          Achievement(
            id: _buildId(
              completedSession.id,
              exerciseId,
              AchievementType.weightPR,
              currentBestWeightSet,
            ),
            exerciseId: exerciseId,
            exerciseName: record.exerciseName,
            type: AchievementType.weightPR,
            weightKg: currentBestWeightSet.weightKg,
            reps: currentBestWeightSet.reps,
            volume: currentBestWeightSet.mainVolume,
            date: sessionDateOnly,
            previousBest: _formatSetBest(prevBestWeightSet),
            sourceSessionId: completedSession.id,
          ),
        );
      }

      // 2. Rep PR: highest reps achieved at the same weight (or heavier) OR an
      // all-time rep record exceeding prior overall max reps.
      final prevOverallBestRepSet = _maxRepSet(priorSets);
      WorkoutSet? repPrWinner;
      WorkoutSet? repPrPrevBest;

      for (final candidate in currentSets) {
        final comparableAtOrAbove = priorSets
            .where((p) => p.weightKg >= candidate.weightKg - 0.0001)
            .toList();
        final hasExactPriorWeight = priorSets.any(
          (p) => (p.weightKg - candidate.weightKg).abs() < 0.0001,
        );

        WorkoutSet? beatenPrev;
        if (hasExactPriorWeight && comparableAtOrAbove.isNotEmpty) {
          final bestAtOrAbove = _maxRepSet(comparableAtOrAbove);
          if (candidate.reps > bestAtOrAbove.reps) {
            beatenPrev = bestAtOrAbove;
          }
        } else if (candidate.reps > prevOverallBestRepSet.reps) {
          beatenPrev = prevOverallBestRepSet;
        }

        if (beatenPrev != null) {
          // Avoid emitting both Weight PR and Rep PR on the exact same set
          // unless reps were actually strictly higher than prior overall max.
          final isSameSetAsWeightPr =
              weightPrWinner != null && weightPrWinner == candidate;
          if (isSameSetAsWeightPr &&
              candidate.reps <= prevOverallBestRepSet.reps) {
            continue;
          }

          if (repPrWinner == null ||
              candidate.reps > repPrWinner.reps ||
              (candidate.reps == repPrWinner.reps &&
                  candidate.weightKg > repPrWinner.weightKg)) {
            repPrWinner = candidate;
            repPrPrevBest = beatenPrev;
          }
        }
      }

      if (repPrWinner != null && repPrPrevBest != null) {
        results.add(
          Achievement(
            id: _buildId(
              completedSession.id,
              exerciseId,
              AchievementType.repPR,
              repPrWinner,
            ),
            exerciseId: exerciseId,
            exerciseName: record.exerciseName,
            type: AchievementType.repPR,
            weightKg: repPrWinner.weightKg,
            reps: repPrWinner.reps,
            volume: repPrWinner.mainVolume,
            date: sessionDateOnly,
            previousBest: _formatSetBest(repPrPrevBest),
            sourceSessionId: completedSession.id,
          ),
        );
      }

      // 3. Volume PR: highest single-set volume (`weightKg × reps`) if not
      // already captured cleanly by a Weight PR or Rep PR on that same set.
      final prevBestVolumeSet = _maxVolumeSet(priorSets);
      final currentBestVolumeSet = _maxVolumeSet(currentSets);
      final alreadyRecognizedSet =
          currentBestVolumeSet == weightPrWinner ||
          currentBestVolumeSet == repPrWinner;

      if (!alreadyRecognizedSet &&
          currentBestVolumeSet.mainVolume > prevBestVolumeSet.mainVolume) {
        results.add(
          Achievement(
            id: _buildId(
              completedSession.id,
              exerciseId,
              AchievementType.volumePR,
              currentBestVolumeSet,
            ),
            exerciseId: exerciseId,
            exerciseName: record.exerciseName,
            type: AchievementType.volumePR,
            weightKg: currentBestVolumeSet.weightKg,
            reps: currentBestVolumeSet.reps,
            volume: currentBestVolumeSet.mainVolume,
            date: sessionDateOnly,
            previousBest: _formatVolumeBest(prevBestVolumeSet),
            sourceSessionId: completedSession.id,
          ),
        );
      }
    }

    return List.unmodifiable(results);
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String _buildId(
    String sessionId,
    String exerciseId,
    AchievementType type,
    WorkoutSet winningSet,
  ) =>
      'pr_${sessionId}_${exerciseId}_${type.name}_${winningSet.weightKg}_${winningSet.reps}';

  static String _formatSetBest(WorkoutSet set) =>
      '${Achievement.formatWeight(set.weightKg)} kg × ${set.reps}';

  static String _formatVolumeBest(WorkoutSet set) {
    final vol = set.mainVolume == set.mainVolume.roundToDouble()
        ? set.mainVolume.toInt().toString()
        : set.mainVolume.toStringAsFixed(1);
    return '${_formatSetBest(set)} ($vol kg vol)';
  }

  static WorkoutSet _maxWeightSet(List<WorkoutSet> sets) {
    return sets.reduce((best, item) {
      if (item.weightKg > best.weightKg) return item;
      if (item.weightKg == best.weightKg && item.reps > best.reps) return item;
      return best;
    });
  }

  static WorkoutSet _maxRepSet(List<WorkoutSet> sets) {
    return sets.reduce((best, item) {
      if (item.reps > best.reps) return item;
      if (item.reps == best.reps && item.weightKg > best.weightKg) return item;
      return best;
    });
  }

  static WorkoutSet _maxVolumeSet(List<WorkoutSet> sets) {
    return sets.reduce((best, item) {
      if (item.mainVolume > best.mainVolume) return item;
      if (item.mainVolume == best.mainVolume && item.weightKg > best.weightKg) {
        return item;
      }
      return best;
    });
  }
}
