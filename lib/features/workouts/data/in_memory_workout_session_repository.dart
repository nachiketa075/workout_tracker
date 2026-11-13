import '../../../core/persistence/app_data_changes.dart';
import '../domain/models/workout_session.dart';
import 'workout_session_repository.dart';

/// Pure in-memory repository for storing and querying completed workout sessions.
///
/// Designed so it can later be swapped with a real database or remote backend.
/// Strictly tracks completed sessions and retrieves historical sessions for the
/// SAME scheduled workout routine and weekday.
class InMemoryWorkoutSessionRepository implements WorkoutSessionRepository {
  InMemoryWorkoutSessionRepository._();
  static final InMemoryWorkoutSessionRepository instance =
      InMemoryWorkoutSessionRepository._();

  final List<WorkoutSession> _sessions = [];

  @override
  void saveSession(WorkoutSession session) {
    final index = _sessions.indexWhere((s) => s.id == session.id);
    if (index >= 0) {
      _sessions[index] = session;
    } else {
      _sessions.add(session);
    }
    AppDataChanges.notify();
  }

  @override
  List<WorkoutSession> getAllSessions() {
    final sorted = List<WorkoutSession>.from(_sessions)
      ..sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(sorted);
  }

  @override
  WorkoutSession? getSessionById(String id) {
    try {
      return _sessions.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  bool _matchesWorkoutDay(
    WorkoutSession session, {
    required String workoutName,
    int? weekday,
  }) {
    final nameMatches =
        session.workoutName.trim().toLowerCase() ==
            workoutName.trim().toLowerCase();
    if (!nameMatches) return false;
    if (weekday != null && session.weekday != weekday) {
      return false;
    }
    return true;
  }

  @override
  WorkoutSession? getCurrentSessionForDate({
    required String workoutName,
    required int weekday,
    required DateTime date,
  }) {
    final targetDateOnly = DateTime(date.year, date.month, date.day);
    for (final session in _sessions) {
      if (!_matchesWorkoutDay(
        session,
        workoutName: workoutName,
        weekday: weekday,
      )) {
        continue;
      }
      final sessionDateOnly = DateTime(
        session.date.year,
        session.date.month,
        session.date.day,
      );
      if (sessionDateOnly == targetDateOnly) {
        return session;
      }
    }
    return null;
  }

  @override
  List<WorkoutSession> getPreviousSessionsForWorkout({
    required String workoutName,
    int? weekday,
    required DateTime beforeDate,
    String? excludeSessionId,
    int limit = 2,
  }) {
    final beforeDateOnly =
        DateTime(beforeDate.year, beforeDate.month, beforeDate.day);

    final matching = _sessions.where((session) {
      if (excludeSessionId != null && session.id == excludeSessionId) {
        return false;
      }

      if (!_matchesWorkoutDay(
        session,
        workoutName: workoutName,
        weekday: weekday,
      )) {
        return false;
      }

      final sessionDateOnly =
          DateTime(session.date.year, session.date.month, session.date.day);
      return sessionDateOnly.isBefore(beforeDateOnly);
    }).toList();

    matching.sort((a, b) => b.date.compareTo(a.date));

    if (matching.length > limit) {
      return List.unmodifiable(matching.sublist(0, limit));
    }
    return List.unmodifiable(matching);
  }

  @override
  WorkoutSession? getPreviousSession({
    required String workoutName,
    int? weekday,
    required DateTime beforeDate,
    String? excludeSessionId,
  }) {
    final list = getPreviousSessionsForWorkout(
      workoutName: workoutName,
      weekday: weekday,
      beforeDate: beforeDate,
      excludeSessionId: excludeSessionId,
      limit: 1,
    );
    return list.isNotEmpty ? list.first : null;
  }

  @override
  WorkoutSession? getSecondPreviousSession({
    required String workoutName,
    int? weekday,
    required DateTime beforeDate,
    String? excludeSessionId,
  }) {
    final list = getPreviousSessionsForWorkout(
      workoutName: workoutName,
      weekday: weekday,
      beforeDate: beforeDate,
      excludeSessionId: excludeSessionId,
      limit: 2,
    );
    return list.length >= 2 ? list[1] : null;
  }

  @override
  SessionHistoryWindow getSessionHistoryWindow({
    required String workoutName,
    required int weekday,
    required DateTime referenceDate,
  }) {
    final current = getCurrentSessionForDate(
      workoutName: workoutName,
      weekday: weekday,
      date: referenceDate,
    );
    final previousList = getPreviousSessionsForWorkout(
      workoutName: workoutName,
      weekday: weekday,
      beforeDate: referenceDate,
      limit: 2,
    );
    return SessionHistoryWindow(
      current: current,
      previous: previousList.isNotEmpty ? previousList[0] : null,
      twoSessionsAgo: previousList.length >= 2 ? previousList[1] : null,
    );
  }

  @override
  void deleteSession(String id) {
    _sessions.removeWhere((s) => s.id == id);
    AppDataChanges.notify();
  }

  @override
  void clear() {
    _sessions.clear();
    AppDataChanges.notify();
  }
}
