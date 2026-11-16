import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workout_tracker/core/database/app_database.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/persistence/storage/drift_storage.dart';
import 'package:workout_tracker/core/persistence/storage/legacy_migration.dart';
import 'package:workout_tracker/core/persistence/storage/shared_prefs_storage.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';

/// A fresh installation must start with no workout data at all: sample data
/// only ever appears when the user taps "Load sample data" in Settings.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = PersistenceService.instance;

  void clearMemory() {
    InMemoryWorkoutSessionRepository.instance.clear();
    InMemoryAchievementRepository.instance.clear();
    InMemoryBodyweightRepository.instance.clear();
    InMemoryLogRepository.instance.clear();
    ThemeNotifier.instance.reset();
    RestTimer.instance.resetForTest();
  }

  void expectCleanState() {
    expect(
      InMemoryLogRepository.instance.getAllSets(),
      isEmpty,
      reason: 'Today starts with no logged sets',
    );
    expect(
      InMemoryWorkoutSessionRepository.instance.getAllSessions(),
      isEmpty,
      reason: 'History and Progress start empty',
    );
    expect(
      InMemoryAchievementRepository.instance.getAllAchievements(),
      isEmpty,
      reason: 'no personal records',
    );
    expect(
      InMemoryBodyweightRepository.instance.getAllEntries(),
      isEmpty,
      reason: 'no bodyweight history',
    );
    expect(ThemeNotifier.instance.isBlackAndWhite, isFalse);
    expect(RestTimer.instance.presetSeconds, 90);
    expect(RestTimer.instance.autoStart, isTrue);

    // The real workout plan is always there.
    expect(WorkoutSchedule.weeklySchedule, hasLength(7));
    expect(
      WorkoutSchedule.weeklySchedule.where((d) => !d.isRestDay),
      hasLength(6),
    );
    expect(
      WorkoutSchedule.getWorkoutForWeekday(DateTime.monday)
          .exercises
          .first
          .name,
      'Deadlift',
    );
  }

  late Directory dir;

  setUp(() async {
    await service.shutdownForTest();
    clearMemory();
    dir = await Directory.systemTemp.createTemp('fresh_install_test');
  });
  tearDown(() async {
    await service.shutdownForTest();
    clearMemory();
    await dir.delete(recursive: true);
  });

  Future<DriftStorage> firstLaunchOnAndroid(SharedPreferences prefs) async {
    final storage = DriftStorage(
      AppDatabase(NativeDatabase(File('${dir.path}/workout_tracker.sqlite'))),
      backupDirectory: () async => Directory('${dir.path}/backups'),
    );
    await storage.open();
    await LegacyMigration(prefs: prefs, storage: storage).run();
    return storage;
  }

  test(
    'a new Android install starts clean, also after the migration step',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await service.init(storage: await firstLaunchOnAndroid(prefs));
      expectCleanState();

      // The database holds the plan but no workout data.
      await service.shutdownForTest();
      final reopened = await firstLaunchOnAndroid(prefs);
      final db = reopened.db;
      expect(await db.select(db.workoutSessions).get(), isEmpty);
      expect(await db.select(db.sessionSets).get(), isEmpty);
      expect(await db.select(db.draftSets).get(), isEmpty);
      expect(await db.select(db.personalRecords).get(), isEmpty);
      expect(await db.select(db.bodyweightEntries).get(), isEmpty);
      expect(await db.select(db.planDays).get(), hasLength(7));

      // Launching again still adds nothing.
      clearMemory();
      await service.init(storage: reopened);
      expectCleanState();
    },
  );

  test('a new browser starts clean', () async {
    SharedPreferences.setMockInitialValues({});
    await service.init(
      storage: SharedPrefsStorage(await SharedPreferences.getInstance()),
    );
    expectCleanState();
  });
}
