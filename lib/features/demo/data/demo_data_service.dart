import 'package:flutter/foundation.dart';

import '../../achievements/data/in_memory_achievement_repository.dart';
import '../../achievements/domain/services/personal_record_service.dart';
import '../../logging/data/in_memory_log_repository.dart';
import '../../logging/domain/models/workout_set.dart';
import '../../today/data/in_memory_bodyweight_repository.dart';
import '../../workouts/data/in_memory_workout_session_repository.dart';
import '../../workouts/data/workout_schedule.dart';
import '../../workouts/domain/models/workout_session.dart';

/// Fills the in-memory repositories with realistic sample workouts so the app
/// can be explored without logging weeks of training by hand.
///
/// Generated data covers the [defaultDays] days before today (today itself is
/// left empty so it can be logged normally) and includes:
/// - one completed session per training day following [WorkoutSchedule]
///   (rest days get no session),
/// - week-over-week progressive overload, so Personal Records are detected,
/// - a mix of effort levels, so Today shows Increase / Maintain / Reduce
///   suggestions,
/// - a daily bodyweight check-in with a gentle downward trend.
class DemoDataService {
  DemoDataService._();
  static final DemoDataService instance = DemoDataService._();

  /// Number of past days filled by [loadSampleData] (8 weeks).
  static const int defaultDays = 56;

  /// Sessions created by a default [loadSampleData]: one per training day
  /// (rest days are skipped). [defaultDays] is a whole number of weeks.
  static int get defaultSessionCount =>
      defaultDays ~/ 7 * (7 - WorkoutSchedule.restWeekdays.length);

  /// Incremented whenever app data is replaced or cleared, so screens that
  /// cache what they read (e.g. tabs kept alive in an `IndexedStack`) can
  /// rebuild from the fresh data.
  final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);

  /// Replaces all app data with [days] days of sample workouts ending
  /// yesterday (relative to [today], which defaults to now).
  ///
  /// Returns the number of workout sessions created.
  int loadSampleData({DateTime? today, int days = defaultDays}) {
    _clearRepositories();

    final now = today ?? DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final sessionRepo = InMemoryWorkoutSessionRepository.instance;
    final achievementRepo = InMemoryAchievementRepository.instance;
    final bodyweightRepo = InMemoryBodyweightRepository.instance;

    var created = 0;
    // Oldest day first so Personal Records are detected chronologically.
    for (var daysAgo = days; daysAgo >= 1; daysAgo--) {
      final date =
          DateTime(todayDate.year, todayDate.month, todayDate.day - daysAgo);
      final week = (days - daysAgo) ~/ 7;
      final isLatestWeek = daysAgo <= 7;
      final workout = WorkoutSchedule.getWorkoutForDate(date);
      bodyweightRepo.setBodyweight(date, _bodyweightFor(days - daysAgo));
      // Rest days stay rest days in the sample history.
      if (workout.isRestDay) continue;
      final sessionId = WorkoutSession.sessionIdFor(date, workout.weekday);

      final exerciseSets = <String, List<WorkoutSet>>{};
      for (var i = 0; i < workout.exercises.length; i++) {
        final exercise = workout.exercises[i];
        // Skip the optional exercise in the first week to mirror real use.
        if (exercise.isOptional && week == 0) continue;
        exerciseSets[exercise.name] = _buildSets(
          exerciseName: exercise.name,
          week: week,
          isLatestWeek: isLatestWeek,
          idPrefix: 'demo-$sessionId-$i',
        );
      }

      final session = WorkoutSession(
        id: sessionId,
        date: date,
        weekday: workout.weekday,
        workoutName: workout.title,
        exerciseSets: exerciseSets,
      );
      sessionRepo.saveSession(session);
      PersonalRecordService.instance.evaluateAndRecordSessionPRs(
        completedSession: session,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );
      created++;
    }

    dataVersion.value++;
    return created;
  }

  /// Removes every workout, logged set, Personal Record, and bodyweight entry.
  void clearAllData() {
    _clearRepositories();
    dataVersion.value++;
  }

  void _clearRepositories() {
    InMemoryWorkoutSessionRepository.instance.clear();
    InMemoryAchievementRepository.instance.clear();
    InMemoryBodyweightRepository.instance.clear();
    InMemoryLogRepository.instance.clear();
  }

  /// Bodyweight trending from ~72.4 kg down by ~1.7 kg over eight weeks,
  /// with a small day-to-day wobble.
  static double _bodyweightFor(int dayIndex) {
    final wobble = ((dayIndex * 7) % 5 - 2) * 0.1;
    final value = 72.4 - dayIndex * 0.03 + wobble;
    return (value * 10).roundToDouble() / 10;
  }

  List<WorkoutSet> _buildSets({
    required String exerciseName,
    required int week,
    required bool isLatestWeek,
    required String idPrefix,
  }) {
    final profile = _profiles[exerciseName] ?? _defaultProfile;
    // Earlier weeks build a clean baseline; the latest week varies effort so
    // the comparison against the week before produces varied suggestions.
    final style = isLatestWeek && week > 0
        ? _styleFor(exerciseName)
        : _EffortStyle.comfortable;

    var weight = profile.startKg + profile.stepKg * week;
    var topReps = profile.reps + profile.repStep * week;

    if (style == _EffortStyle.offDay) {
      // A rough session: lighter than last week and still a grind.
      weight = profile.stepKg > 0
          ? profile.startKg + profile.stepKg * (week - 2)
          : weight;
      topReps = profile.stepKg > 0
          ? topReps - 1
          : (profile.reps + profile.repStep * (week - 1)) * 2 ~/ 3;
    }

    final drops = topReps <= 6 ? const [0, 0, 1, 1] : const [0, 1, 2, 2];
    final sets = <WorkoutSet>[];
    for (var s = 0; s < profile.sets; s++) {
      final reps = (topReps - drops[s]).clamp(1, 100);
      final isLastSet = s == profile.sets - 1;
      final int hard;
      switch (style) {
        case _EffortStyle.comfortable:
          hard = 0;
        case _EffortStyle.pushing:
        case _EffortStyle.offDay:
          hard = isLastSet ? (reps + 1) ~/ 2 : 1;
      }
      final medium = ((reps - hard) / 3).ceil() + s;
      final clampedMedium = medium.clamp(0, reps - hard);
      final easy = reps - hard - clampedMedium;

      sets.add(
        WorkoutSet(
          id: '$idPrefix-$s',
          weightKg: weight,
          reps: reps,
          easyReps: easy,
          mediumReps: clampedMedium,
          hardReps: hard,
        ),
      );
    }
    return sets;
  }

  /// Deterministically assigns an effort style to each exercise for the most
  /// recent week, giving roughly 2/5 comfortable (→ Increase), 2/5 pushing
  /// (→ Maintain), and 1/5 off-day (→ Reduce) suggestions.
  static _EffortStyle _styleFor(String exerciseName) {
    final hash = exerciseName.codeUnits.fold<int>(0, (sum, c) => sum + c);
    switch (hash % 5) {
      case 0:
      case 1:
        return _EffortStyle.comfortable;
      case 2:
      case 3:
        return _EffortStyle.pushing;
      default:
        return _EffortStyle.offDay;
    }
  }

  static const _defaultProfile = _ExerciseProfile(20, 2.5, 10);

  /// Starting weight (kg), weekly weight increase (kg), and top-set reps for
  /// each scheduled exercise. Exercises with no weight step add a rep each
  /// week instead. Bodyweight and core moves start at 0 kg; for timed holds
  /// (Plank, Side Plank) the "reps" are seconds, as they are logged.
  static const Map<String, _ExerciseProfile> _profiles = {
    // Monday — Back + Forearms
    'Pull-Ups': _ExerciseProfile(0, 0, 8, repStep: 1),
    'Push-Ups': _ExerciseProfile(0, 0, 12, repStep: 1),
    'Deadlift': _ExerciseProfile(80, 5, 5, sets: 4),
    'Lat Pulldown': _ExerciseProfile(45, 2.5, 10),
    'Seated Row': _ExerciseProfile(40, 2.5, 10),
    'Straight-Arm Pulldown': _ExerciseProfile(20, 2.5, 12),
    'Wrist Curl': _ExerciseProfile(10, 0, 12, repStep: 1),
    'Reverse Wrist Curl': _ExerciseProfile(7.5, 0, 12, repStep: 1),
    'Plank': _ExerciseProfile(0, 0, 30, repStep: 5),
    // Tuesday / Saturday — Chest + Shoulders
    // Weighted Dips log only the added weight, so they start from none.
    'Weighted Dips': _ExerciseProfile(0, 2.5, 8),
    'Lying Leg Raise': _ExerciseProfile(0, 0, 10, repStep: 1),
    'Walking Lunges': _ExerciseProfile(0, 0, 10, repStep: 1),
    'Crunches': _ExerciseProfile(0, 0, 15, repStep: 1),
    'Incline Dumbbell Press': _ExerciseProfile(20, 2, 10),
    'Incline Smith Machine Press': _ExerciseProfile(40, 2.5, 10),
    'Flat Bench Press': _ExerciseProfile(60, 2.5, 8, sets: 4),
    'Decline Dumbbell Press': _ExerciseProfile(22, 2, 10),
    'Pec Deck Fly': _ExerciseProfile(40, 5, 12),
    'Smith Machine Shoulder Press': _ExerciseProfile(30, 2.5, 10),
    'Dumbbell Lateral Raise': _ExerciseProfile(8, 0, 12, repStep: 1),
    'Incline Bench Press': _ExerciseProfile(50, 2.5, 8, sets: 4),
    'Flat Dumbbell Press': _ExerciseProfile(24, 2, 10),
    'Reverse Pec Deck': _ExerciseProfile(30, 5, 12),
    // Wednesday / Sunday — Arms
    'Preacher Curl': _ExerciseProfile(20, 2.5, 10),
    'Barbell Curl': _ExerciseProfile(25, 2.5, 10),
    'Dumbbell Curl': _ExerciseProfile(12, 0, 10, repStep: 1),
    'Hammer Curl': _ExerciseProfile(14, 0, 10, repStep: 1),
    'Triceps Pushdown': _ExerciseProfile(25, 2.5, 12),
    'Single-Arm Cable Pushdown': _ExerciseProfile(10, 0, 12, repStep: 1),
    'Double-Arm Overhead Triceps Extension': _ExerciseProfile(20, 2.5, 12),
    'Close-Grip Smith Bench Press': _ExerciseProfile(40, 2.5, 8, sets: 4),
    'Overhead Dumbbell Triceps Extension': _ExerciseProfile(18, 2, 10),
    'Lying Dumbbell Triceps Extension':
        _ExerciseProfile(12, 0, 10, repStep: 1),
    'Dumbbell Hammer Curl': _ExerciseProfile(14, 0, 10, repStep: 1),
    'Alternating Dumbbell Curl': _ExerciseProfile(12, 0, 10, repStep: 1),
    // Thursday — Legs
    'Barbell Back Squat': _ExerciseProfile(70, 5, 6, sets: 4),
    'Lunges': _ExerciseProfile(16, 2, 10),
    'Leg Extension': _ExerciseProfile(45, 5, 12),
    'Seated / Lying Leg Curl': _ExerciseProfile(35, 5, 12),
    'Seated Calf Raise': _ExerciseProfile(40, 5, 15),
    'Leg Press': _ExerciseProfile(100, 10, 12),
    'Hanging Leg Raise': _ExerciseProfile(0, 0, 10, repStep: 1),
    'Bodyweight Squats': _ExerciseProfile(0, 0, 20, repStep: 1, sets: 2),
    'Side Plank': _ExerciseProfile(0, 0, 20, repStep: 5, sets: 2),
    // Friday — Back + Rear Delts
    'Chin-Ups': _ExerciseProfile(0, 0, 7, repStep: 1, sets: 4),
    'Seated Cable Row': _ExerciseProfile(40, 2.5, 10),
    'Dumbbell Rear Delt Fly': _ExerciseProfile(6, 0, 12, repStep: 1),
    'Hanging Knee Raise': _ExerciseProfile(0, 0, 8, repStep: 1),
    'Chest-Supported T-Bar Row': _ExerciseProfile(40, 5, 10),
    'Neutral-Grip Lat Pulldown': _ExerciseProfile(50, 2.5, 10),
    'Chest-Supported Dumbbell Row': _ExerciseProfile(22, 2, 10),
    'Dumbbell Shrugs': _ExerciseProfile(25, 2.5, 12),
  };
}

enum _EffortStyle { comfortable, pushing, offDay }

@immutable
class _ExerciseProfile {
  const _ExerciseProfile(
    this.startKg,
    this.stepKg,
    this.reps, {
    this.repStep = 0,
    this.sets = 3,
  });

  final double startKg;
  final double stepKg;
  final int reps;
  final int repStep;
  final int sets;
}
