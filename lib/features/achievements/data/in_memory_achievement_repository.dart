import '../../../core/persistence/app_data_changes.dart';
import '../domain/models/achievement.dart';
import 'achievement_repository.dart';

/// Pure in-memory append-only repository storing Personal Record achievements.
///
/// Designed behind [AchievementRepository] so local database persistence can be
/// plugged in cleanly in a future phase without altering domain or UI code.
class InMemoryAchievementRepository implements AchievementRepository {
  InMemoryAchievementRepository._();
  static final InMemoryAchievementRepository instance =
      InMemoryAchievementRepository._();

  final List<Achievement> _achievements = [];

  @override
  void addAchievement(Achievement achievement) {
    final alreadyExists = _achievements.any(
      (existing) =>
          existing.id == achievement.id ||
          (existing.sourceSessionId == achievement.sourceSessionId &&
              existing.exerciseId == achievement.exerciseId &&
              existing.type == achievement.type &&
              existing.weightKg == achievement.weightKg &&
              existing.reps == achievement.reps),
    );
    if (!alreadyExists) {
      _achievements.add(achievement);
      AppDataChanges.notify();
    }
  }

  @override
  void addAchievements(Iterable<Achievement> achievements) {
    for (final achievement in achievements) {
      addAchievement(achievement);
    }
  }

  List<Achievement> _sortChronologicalDescending(Iterable<Achievement> items) {
    final list = items.toList();
    // Preserve insertion sequence index as tie-breaker so later milestones on
    // the same date still appear newest-first.
    final indexMap = <String, int>{
      for (int i = 0; i < _achievements.length; i++) _achievements[i].id: i,
    };
    list.sort((a, b) {
      final dateCmp = b.date.compareTo(a.date);
      if (dateCmp != 0) return dateCmp;
      return (indexMap[b.id] ?? 0).compareTo(indexMap[a.id] ?? 0);
    });
    return List.unmodifiable(list);
  }

  @override
  List<Achievement> getAllAchievements() =>
      _sortChronologicalDescending(_achievements);

  /// Every record in the order it was added (oldest first), so storage can
  /// restore the same order.
  List<Achievement> getAllInInsertionOrder() =>
      List.unmodifiable(_achievements);

  @override
  List<Achievement> getAchievementsForExercise(String exerciseNameOrId) {
    final targetId = Achievement.canonicalExerciseId(exerciseNameOrId);
    final matches = _achievements.where(
      (a) =>
          a.exerciseId == targetId ||
          Achievement.canonicalExerciseId(a.exerciseName) == targetId,
    );
    return _sortChronologicalDescending(matches);
  }

  @override
  List<Achievement> getAchievementsForSession(String sessionId) =>
      _sortChronologicalDescending(
        _achievements.where((a) => a.sourceSessionId == sessionId),
      );

  @override
  Achievement? getLatestAchievementForExercise(String exerciseNameOrId) {
    final list = getAchievementsForExercise(exerciseNameOrId);
    return list.isNotEmpty ? list.first : null;
  }

  @override
  void removeAchievementsForSession(String sessionId) {
    final before = _achievements.length;
    _achievements.removeWhere((a) => a.sourceSessionId == sessionId);
    if (_achievements.length != before) {
      AppDataChanges.notify();
    }
  }

  @override
  void clear() {
    _achievements.clear();
    AppDataChanges.notify();
  }
}
