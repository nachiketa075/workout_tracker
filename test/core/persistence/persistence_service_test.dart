import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/models/achievement.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sessions = InMemoryWorkoutSessionRepository.instance;
  final achievements = InMemoryAchievementRepository.instance;
  final bodyweights = InMemoryBodyweightRepository.instance;
  final logs = InMemoryLogRepository.instance;
  final service = PersistenceService.instance;

  void clearAll() {
    service.detach();
    sessions.clear();
    achievements.clear();
    bodyweights.clear();
    logs.clear();
    ThemeNotifier.instance.reset();
  }

  setUp(clearAll);
  tearDown(clearAll);

  const set1 = WorkoutSet(
    id: 's1',
    weightKg: 80,
    reps: 6,
    easyReps: 2,
    mediumReps: 3,
    hardReps: 1,
  );
  const set2 = WorkoutSet(
    id: 's2',
    weightKg: 82.5,
    reps: 5,
    easyReps: 0,
    mediumReps: 3,
    hardReps: 2,
  );

  test('saves all data and restores it on the next launch', () async {
    SharedPreferences.setMockInitialValues({});
    await service.init();

    final session = WorkoutSession(
      id: 'session-2026-11-10-2',
      date: DateTime(2026, 11, 10),
      weekday: 2,
      workoutName: 'Chest + Shoulders',
      exerciseSets: const {
        'Flat Bench Press': [set1, set2],
      },
    );
    sessions.saveSession(session);
    achievements.addAchievement(
      Achievement(
        id: 'pr-1',
        exerciseId: 'flat bench press',
        exerciseName: 'Flat Bench Press',
        type: AchievementType.weightPR,
        weightKg: 82.5,
        reps: 5,
        volume: 412.5,
        date: DateTime(2026, 11, 10),
        previousBest: '80 kg × 6',
        sourceSessionId: 'session-2026-11-10-2',
      ),
    );
    bodyweights.setBodyweight(DateTime(2026, 11, 10), 71.8);
    logs.addSet('Deadlift', set1);
    ThemeNotifier.instance.setBlackAndWhite(true);

    await service.saveNow();

    // Simulate a fresh launch: everything in memory is gone.
    clearAll();
    expect(sessions.getAllSessions(), isEmpty);
    expect(ThemeNotifier.instance.isBlackAndWhite, isFalse);

    await service.init();

    final restored = sessions.getAllSessions();
    expect(restored, hasLength(1));
    expect(jsonEncode(restored.first.toJson()), jsonEncode(session.toJson()));
    expect(
      restored.first.getSetsForExercise('Flat Bench Press'),
      const [set1, set2],
    );

    final restoredPrs = achievements.getAllAchievements();
    expect(restoredPrs, hasLength(1));
    expect(restoredPrs.first.id, 'pr-1');
    expect(restoredPrs.first.type, AchievementType.weightPR);
    expect(restoredPrs.first.previousBest, '80 kg × 6');

    expect(bodyweights.getWeightForDate(DateTime(2026, 11, 10)), 71.8);
    expect(logs.getSetsForExercise('Deadlift'), const [set1]);
    expect(ThemeNotifier.instance.isBlackAndWhite, isTrue);
  });

  test('restores a full set of sample data unchanged', () async {
    SharedPreferences.setMockInitialValues({});
    await service.init();

    final today = DateTime(2026, 11, 12);
    DemoDataService.instance.loadSampleData(today: today);
    final savedSessions = jsonEncode(
      [for (final s in sessions.getAllSessions()) s.toJson()],
    );
    final savedPrCount = achievements.getAllAchievements().length;

    await service.saveNow();
    clearAll();
    await service.init();

    expect(
      jsonEncode([for (final s in sessions.getAllSessions()) s.toJson()]),
      savedSessions,
    );
    expect(achievements.getAllAchievements().length, savedPrCount);
  });

  test('ignores corrupt stored data and starts fresh', () async {
    SharedPreferences.setMockInitialValues({
      PersistenceService.storageKey: '{not valid json',
    });

    await service.init();

    expect(sessions.getAllSessions(), isEmpty);
    expect(achievements.getAllAchievements(), isEmpty);

    // The app still works and can save after ignoring the bad data.
    logs.addSet('Deadlift', set1);
    await service.saveNow();
    clearAll();
    await service.init();
    expect(logs.getSetsForExercise('Deadlift'), const [set1]);
  });

  test('clearing all data persists the empty state', () async {
    SharedPreferences.setMockInitialValues({});
    await service.init();
    DemoDataService.instance.loadSampleData(today: DateTime(2026, 11, 12));
    await service.saveNow();

    DemoDataService.instance.clearAllData();
    await service.saveNow();

    clearAll();
    await service.init();
    expect(sessions.getAllSessions(), isEmpty);
    expect(achievements.getAllAchievements(), isEmpty);
    expect(logs.getAllSets(), isEmpty);
  });
}
