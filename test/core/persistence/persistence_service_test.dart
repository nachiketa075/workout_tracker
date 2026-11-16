import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workout_tracker/core/database/app_database.dart';
import 'package:workout_tracker/core/persistence/app_snapshot.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/persistence/storage/app_storage.dart';
import 'package:workout_tracker/core/persistence/storage/drift_storage.dart';
import 'package:workout_tracker/core/persistence/storage/shared_prefs_storage.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/models/achievement.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

/// Opens the same storage again, as a fresh app launch would.
typedef StorageLauncher = Future<AppStorage> Function();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sessions = InMemoryWorkoutSessionRepository.instance;
  final achievements = InMemoryAchievementRepository.instance;
  final bodyweights = InMemoryBodyweightRepository.instance;
  final logs = InMemoryLogRepository.instance;
  final service = PersistenceService.instance;

  void clearMemory() {
    sessions.clear();
    achievements.clear();
    bodyweights.clear();
    logs.clear();
    ThemeNotifier.instance.reset();
    RestTimer.instance.resetForTest();
  }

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

  // Both backends must behave the same: SQLite (Android) and browser storage.
  final backends = <String, Future<StorageLauncher> Function()>{
    'SQLite': () async {
      final dir = await Directory.systemTemp.createTemp('persistence_test');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/workout_tracker.sqlite');
      return () async {
        final storage = DriftStorage(
          AppDatabase(NativeDatabase(file)),
          backupDirectory: () async => Directory('${dir.path}/backups'),
        );
        await storage.open();
        return storage;
      };
    },
    'browser storage': () async {
      SharedPreferences.setMockInitialValues({});
      return () async =>
          SharedPrefsStorage(await SharedPreferences.getInstance());
    },
  };

  for (final MapEntry(key: name, value: makeLauncher) in backends.entries) {
    group('$name persistence', () {
      late StorageLauncher launcher;

      /// Simulates closing the app and starting it again.
      Future<void> relaunch() async {
        await service.shutdownForTest();
        clearMemory();
        await service.init(storage: await launcher());
      }

      setUp(() async {
        await service.shutdownForTest();
        clearMemory();
        launcher = await makeLauncher();
        await service.init(storage: await launcher());
      });
      tearDown(() async {
        await service.shutdownForTest();
        clearMemory();
      });

      test('saves all data and restores it on the next launch', () async {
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
        RestTimer.instance.selectPreset(120);

        await service.saveNow();
        await relaunch();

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
        expect(RestTimer.instance.presetSeconds, 120);
      });

      test('restores a full set of sample data unchanged', () async {
        DemoDataService.instance.loadSampleData(today: DateTime(2026, 11, 12));
        final savedSessions =
            jsonEncode([for (final s in sessions.getAllSessions()) s.toJson()]);
        final savedPrs = jsonEncode(
            [for (final a in achievements.getAllAchievements()) a.toJson()]);
        final savedWeights = jsonEncode(
            [for (final b in bodyweights.getAllEntries()) b.toJson()]);

        await service.saveNow();
        await relaunch();

        expect(
          jsonEncode([for (final s in sessions.getAllSessions()) s.toJson()]),
          savedSessions,
        );
        expect(
          jsonEncode(
              [for (final a in achievements.getAllAchievements()) a.toJson()]),
          savedPrs,
          reason: 'records and their order are preserved',
        );
        expect(
          jsonEncode([for (final b in bodyweights.getAllEntries()) b.toJson()]),
          savedWeights,
        );
      });

      test('edits and deletions are saved', () async {
        logs.addSet('Deadlift', set1);
        logs.addSet('Deadlift', set2);
        await service.saveNow();

        logs.updateSet('Deadlift', set1.copyWith(weightKg: 90));
        logs.deleteSet('Deadlift', 's2');
        bodyweights.setBodyweight(DateTime(2026, 11, 10), 70);
        await service.saveNow();
        bodyweights.setBodyweight(DateTime(2026, 11, 10), null);
        await service.saveNow();
        await relaunch();

        expect(logs.getSetsForExercise('Deadlift'), [set1.copyWith(weightKg: 90)]);
        expect(bodyweights.getAllEntries(), isEmpty);
      });

      test('clearing all data persists the empty state', () async {
        DemoDataService.instance.loadSampleData(today: DateTime(2026, 11, 12));
        await service.saveNow();

        DemoDataService.instance.clearAllData();
        await service.saveNow();
        await relaunch();

        expect(sessions.getAllSessions(), isEmpty);
        expect(achievements.getAllAchievements(), isEmpty);
        expect(logs.getAllSets(), isEmpty);
      });

      test('changes are saved automatically shortly after they happen',
          () async {
        logs.addSet('Deadlift', set1);
        // No explicit save: the debounced write runs on its own.
        await Future<void>.delayed(const Duration(milliseconds: 600));
        await relaunch();
        expect(logs.getSetsForExercise('Deadlift'), const [set1]);
      });
    });
  }

  group('browser storage', () {
    setUp(() async {
      await service.shutdownForTest();
      clearMemory();
    });
    tearDown(() async {
      await service.shutdownForTest();
      clearMemory();
    });

    test('ignores unreadable stored data, starts fresh and keeps a copy',
        () async {
      SharedPreferences.setMockInitialValues({
        PersistenceService.storageKey: '{not valid json',
      });
      final prefs = await SharedPreferences.getInstance();
      await service.init(storage: SharedPrefsStorage(prefs));

      expect(sessions.getAllSessions(), isEmpty);

      // The app still works and can save after ignoring the bad data.
      logs.addSet('Deadlift', set1);
      await service.saveNow();
      await service.shutdownForTest();
      clearMemory();
      await service.init(storage: SharedPrefsStorage(prefs));
      expect(logs.getSetsForExercise('Deadlift'), const [set1]);

      // The unreadable text was kept instead of being overwritten.
      final kept = prefs
          .getKeys()
          .where((k) => k.startsWith('${PersistenceService.storageKey}_unreadable_'));
      expect(kept, hasLength(1));
      expect(prefs.getString(kept.single), '{not valid json');
    });

    test('reads data saved by earlier app versions', () async {
      // Earlier versions listed personal records newest first.
      final older = Achievement(
        id: 'pr-old',
        exerciseId: 'deadlift',
        exerciseName: 'Deadlift',
        type: AchievementType.weightPR,
        weightKg: 100,
        reps: 5,
        volume: 500,
        date: DateTime(2026, 11, 2),
        previousBest: '',
        sourceSessionId: 'a',
      );
      final newer = Achievement(
        id: 'pr-new',
        exerciseId: 'deadlift',
        exerciseName: 'Deadlift',
        type: AchievementType.weightPR,
        weightKg: 110,
        reps: 5,
        volume: 550,
        date: DateTime(2026, 11, 9),
        previousBest: '',
        sourceSessionId: 'b',
      );
      SharedPreferences.setMockInitialValues({
        PersistenceService.storageKey: jsonEncode({
          'version': 1,
          'blackAndWhite': true,
          'sessions': [],
          'achievements': [newer.toJson(), older.toJson()],
          'bodyweights': [],
          'logs': {},
        }),
      });
      await service.init(
        storage: SharedPrefsStorage(await SharedPreferences.getInstance()),
      );

      expect(achievements.getAllInInsertionOrder().map((a) => a.id),
          ['pr-old', 'pr-new']);
      expect(ThemeNotifier.instance.isBlackAndWhite, isTrue);
    });
  });

  group('save errors', () {
    tearDown(() async {
      await service.shutdownForTest();
      clearMemory();
    });

    test('a failed save is reported and not treated as saved', () async {
      final storage = _FlakyStorage();
      await service.init(storage: storage);

      storage.failNext = true;
      logs.addSet('Deadlift', set1);
      await expectLater(service.saveNow(), throwsA(isA<StorageException>()));
      expect(service.saveError.value, contains('disk full'));
      expect(storage.saved, isNull);

      // The next save retries and clears the error.
      await service.saveNow();
      expect(service.saveError.value, isNull);
      expect(storage.saved!.draftSets['Deadlift'], const [set1]);
    });
  });
}

/// In-memory storage whose next save can be made to fail.
class _FlakyStorage implements AppStorage {
  bool failNext = false;
  AppSnapshot? saved;

  @override
  String get kind => 'test';

  @override
  int? get schemaVersion => null;

  @override
  Future<void> close() async {}

  @override
  Future<String> keepSafetyBackup(String backupJson) async => 'memory';

  @override
  Future<AppSnapshot> load() async => AppSnapshot.empty;

  @override
  Future<String?> readMeta(String key) async => null;

  @override
  Future<void> save(AppSnapshot snapshot) async {
    if (failNext) {
      failNext = false;
      throw const StorageException('disk full');
    }
    saved = snapshot;
  }

  @override
  Future<void> writeMeta(String key, String value) async {}
}
