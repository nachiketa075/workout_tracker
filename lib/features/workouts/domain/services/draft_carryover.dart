import 'package:flutter/foundation.dart';

import '../../../achievements/data/achievement_repository.dart';
import '../../../achievements/data/in_memory_achievement_repository.dart';
import '../../../achievements/domain/services/personal_record_service.dart';
import '../../../logging/data/in_memory_log_repository.dart';
import '../../data/in_memory_workout_session_repository.dart';
import '../../data/workout_schedule.dart';
import '../../data/workout_session_repository.dart';
import '../models/workout_session.dart';
import 'session_editor.dart';

/// Sets that were saved into an earlier day's workout, for the message
/// shown to the user.
@immutable
class CarriedOverDraft {
  const CarriedOverDraft({
    required this.day,
    required this.workoutName,
    required this.setCount,
    required this.createdWorkout,
  });

  /// The day the sets were logged on.
  final DateTime day;

  /// The workout they were saved into.
  final String workoutName;

  /// How many sets were saved.
  final int setCount;

  /// Whether that day's workout was created now (it was never completed).
  final bool createdWorkout;
}

/// Keeps the sets logged on the Today tab with the day they were done on.
///
/// Those sets stay in the Today tab's log until the workout is completed.
/// Once their day is over they are not today's work any more: [run] saves
/// them into the workout of the day they were logged on — creating it when
/// "Complete Workout" was never tapped — so however much was done that day
/// is that day's record, and none of it is ever counted again on a later
/// day.
class DraftCarryover {
  const DraftCarryover._();

  /// Moves every set logged on a day before [today] into that day's own
  /// workout. Returns what was saved, oldest day first (empty when nothing
  /// was left over).
  static List<CarriedOverDraft> run({
    required DateTime today,
    InMemoryLogRepository? logRepository,
    WorkoutSessionRepository? sessionRepository,
    AchievementRepository? achievementRepository,
  }) {
    final logs = logRepository ?? InMemoryLogRepository.instance;
    final leftovers = logs.takeSetsLoggedBefore(today);
    if (leftovers.isEmpty) return const [];

    final sessions =
        sessionRepository ?? InMemoryWorkoutSessionRepository.instance;
    final achievements =
        achievementRepository ?? InMemoryAchievementRepository.instance;

    final saved = <CarriedOverDraft>[];
    for (final leftover in leftovers) {
      final result = _saveIntoDay(leftover, sessions);
      if (result != null) saved.add(result);
    }
    if (saved.isEmpty) return const [];

    // Later workouts were compared with these, so their records are worked
    // out again too.
    PersonalRecordService.instance.recalculateFrom(
      from: saved.first.day,
      sessionRepository: sessions,
      achievementRepository: achievements,
    );
    return saved;
  }

  static CarriedOverDraft? _saveIntoDay(
    LeftoverDraftSets leftover,
    WorkoutSessionRepository sessions,
  ) {
    final day = leftover.day;
    final workout = WorkoutSchedule.getWorkoutForDate(day);
    final id = WorkoutSession.sessionIdFor(day, workout.weekday);
    final existing = _sessionOn(sessions, day) ?? sessions.getSessionById(id);
    final editor = SessionEditor(
      existing ??
          WorkoutSession(
            id: id,
            date: day,
            weekday: workout.weekday,
            workoutName: workout.title,
            exerciseSets: const {},
          ),
    );

    var added = 0;
    for (final entry in leftover.sets.entries) {
      // Sets already saved by "Complete Workout" stay as they are.
      final savedIds = {
        for (final set in editor.getSetsForExercise(entry.key)) set.id,
      };
      for (final set in entry.value) {
        if (savedIds.contains(set.id)) continue;
        editor.addSet(entry.key, set);
        added++;
      }
    }
    final updated = editor.buildSession();
    editor.dispose();
    if (added == 0) return null;

    sessions.saveSession(updated);
    return CarriedOverDraft(
      day: day,
      workoutName: updated.workoutName,
      setCount: added,
      createdWorkout: existing == null,
    );
  }

  static WorkoutSession? _sessionOn(
    WorkoutSessionRepository sessions,
    DateTime day,
  ) {
    for (final session in sessions.getAllSessions()) {
      if (session.date.year == day.year &&
          session.date.month == day.month &&
          session.date.day == day.day) {
        return session;
      }
    }
    return null;
  }
}
