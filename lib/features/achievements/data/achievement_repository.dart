import '../domain/models/achievement.dart';

/// Append-only storage abstraction for user Personal Record achievements.
///
/// New achievements are always appended and never overwrite or delete earlier
/// historical milestones.
abstract class AchievementRepository {
  void addAchievement(Achievement achievement);

  void addAchievements(Iterable<Achievement> achievements);

  List<Achievement> getAllAchievements();

  List<Achievement> getAchievementsForExercise(String exerciseNameOrId);

  List<Achievement> getAchievementsForSession(String sessionId);

  Achievement? getLatestAchievementForExercise(String exerciseNameOrId);

  void clear();
}
