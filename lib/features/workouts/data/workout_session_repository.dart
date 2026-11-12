import '../domain/models/workout_session.dart';

/// Storage abstraction for completed workout sessions.
///
/// Allows swapping the in-memory repository with local SQLite/Hive or cloud
/// storage in a future phase without changing domain or UI code.
abstract class WorkoutSessionRepository {
  void saveSession(WorkoutSession session);

  List<WorkoutSession> getAllSessions();

  WorkoutSession? getSessionById(String id);

  WorkoutSession? getCurrentSessionForDate({
    required String workoutName,
    required int weekday,
    required DateTime date,
  });

  List<WorkoutSession> getPreviousSessionsForWorkout({
    required String workoutName,
    int? weekday,
    required DateTime beforeDate,
    String? excludeSessionId,
    int limit = 2,
  });

  WorkoutSession? getPreviousSession({
    required String workoutName,
    int? weekday,
    required DateTime beforeDate,
    String? excludeSessionId,
  });

  WorkoutSession? getSecondPreviousSession({
    required String workoutName,
    int? weekday,
    required DateTime beforeDate,
    String? excludeSessionId,
  });

  SessionHistoryWindow getSessionHistoryWindow({
    required String workoutName,
    required int weekday,
    required DateTime referenceDate,
  });

  void deleteSession(String id);

  void clear();
}
