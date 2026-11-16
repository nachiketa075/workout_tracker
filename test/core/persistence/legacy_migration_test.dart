import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workout_tracker/core/database/app_database.dart';
import 'package:workout_tracker/core/persistence/app_snapshot.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/persistence/storage/drift_storage.dart';
import 'package:workout_tracker/core/persistence/storage/legacy_migration.dart';
import 'package:workout_tracker/core/persistence/storage/shared_prefs_storage.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/progress/domain/services/training_analytics.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';
import 'package:workout_tracker/features/workouts/domain/services/progression_suggestion_service.dart';

/// DriftStorage that can simulate a crash in the middle of a transaction.
class _CrashingStorage extends DriftStorage {
  _CrashingStorage(super.db, {required super.backupDirectory});

  bool crash = false;

  @override
  Future<void> saveVerified(
    AppSnapshot snapshot, {
    Future<void> Function()? verify,
  }) =>
      super.saveVerified(snapshot, verify: () async {
        await verify?.call();
        if (crash) throw StateError('app killed mid-migration');
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sessions = InMemoryWorkoutSessionRepository.instance;
  final achievements = InMemoryAchievementRepository.instance;
  final bodyweights = InMemoryBodyweightRepository.instance;
  final logs = InMemoryLogRepository.instance;
  final service = PersistenceService.instance;
  final today = DateTime(2026, 11, 12);

  void clearMemory() {
    sessions.clear();
    achievements.clear();
    bodyweights.clear();
    logs.clear();
    ThemeNotifier.instance.reset();
    RestTimer.instance.resetForTest();
  }

  late Directory dir;
  late File dbFile;
  late Directory backups;

  setUp(() async {
    await service.shutdownForTest();
    clearMemory();
    dir = await Directory.systemTemp.createTemp('legacy_migration_test');
    dbFile = File('${dir.path}/workout_tracker.sqlite');
    backups = Directory('${dir.path}/backups');
  });
  tearDown(() async {
    await service.shutdownForTest();
    clearMemory();
    await dir.delete(recursive: true);
  });

  Future<_CrashingStorage> openDb() async {
    final storage = _CrashingStorage(
      AppDatabase(NativeDatabase(dbFile)),
      backupDirectory: () async => backups,
    );
    await storage.open();
    return storage;
  }

  /// Sample data written exactly as earlier app versions stored it.
  String legacyBlob() {
    DemoDataService.instance.loadSampleData(today: today);
    logs.addSet(
      'Deadlift',
      const WorkoutSet(
        id: 'draft-1',
        weightKg: 100,
        reps: 5,
        easyReps: 1,
        mediumReps: 3,
        hardReps: 1,
      ),
    );
    ThemeNotifier.instance.setBlackAndWhite(true);
    final blob = jsonEncode({
      'version': 1,
      'blackAndWhite': ThemeNotifier.instance.isBlackAndWhite,
      'sessions': [for (final s in sessions.getAllSessions()) s.toJson()],
      // Earlier versions listed records newest first.
      'achievements': [
        for (final a in achievements.getAllAchievements()) a.toJson(),
      ],
      'bodyweights': [for (final b in bodyweights.getAllEntries()) b.toJson()],
      'logs': {
        for (final e in logs.getAllSets().entries)
          e.key: [for (final s in e.value) s.toJson()],
      },
    });
    return blob;
  }

  Future<SharedPreferences> prefsWith(String? blob) async {
    SharedPreferences.setMockInitialValues({
      SharedPrefsStorage.dataKey: ?blob,
    });
    return SharedPreferences.getInstance();
  }

  test('moves earlier data into SQLite with every ID and value intact',
      () async {
    final blob = legacyBlob();
    final expectedSessions =
        jsonEncode([for (final s in sessions.getAllSessions()) s.toJson()]);
    final expectedRecords = [
      for (final a in achievements.getAllInInsertionOrder()) a.id,
    ];
    final expectedWeights =
        jsonEncode([for (final b in bodyweights.getAllEntries()) b.toJson()]);
    clearMemory();

    final prefs = await prefsWith(blob);
    final storage = await openDb();
    final result = await LegacyMigration(prefs: prefs, storage: storage).run();

    expect(result.status, LegacyMigrationStatus.migrated);
    expect(result.counts['sessions'], DemoDataService.defaultSessionCount);
    expect(result.conflicts, 0);

    // An untouched copy of the earlier data was written first.
    expect(File(result.backupPath!).readAsStringSync(), blob);
    // The earlier data itself is left in place.
    expect(prefs.getString(SharedPrefsStorage.dataKey), blob);
    expect(prefs.getString(LegacyMigration.engineKey), 'sqlite');

    // Load it the way the app does at launch.
    await service.init(storage: storage);
    expect(
      jsonEncode([for (final s in sessions.getAllSessions()) s.toJson()]),
      expectedSessions,
    );
    expect(
      [for (final a in achievements.getAllInInsertionOrder()) a.id],
      expectedRecords,
      reason: 'IDs and the order records were achieved in are preserved',
    );
    expect(
      jsonEncode([for (final b in bodyweights.getAllEntries()) b.toJson()]),
      expectedWeights,
    );
    expect(logs.getSetsForExercise('Deadlift').single.id, 'draft-1');
    expect(ThemeNotifier.instance.isBlackAndWhite, isTrue);
  });

  test('analytics, PRs and progression are identical after migrating',
      () async {
    final blob = legacyBlob();
    final before = _analyticsFingerprint();
    clearMemory();

    final storage = await openDb();
    await LegacyMigration(prefs: await prefsWith(blob), storage: storage).run();
    await service.init(storage: storage);

    expect(_analyticsFingerprint(), before);
  });

  test('running again does nothing and never duplicates records', () async {
    final blob = legacyBlob();
    clearMemory();
    final prefs = await prefsWith(blob);
    final storage = await openDb();

    await LegacyMigration(prefs: prefs, storage: storage).run();
    final second = await LegacyMigration(prefs: prefs, storage: storage).run();
    expect(second.status, LegacyMigrationStatus.alreadyDone);

    final db = storage.db;
    expect(await db.sessionsDao.countActiveSessions(),
        DemoDataService.defaultSessionCount);
    expect(await db.select(db.workoutSessions).get(),
        hasLength(DemoDataService.defaultSessionCount));
    await storage.close();
  });

  test('a crash mid-migration changes nothing and a retry completes once',
      () async {
    final blob = legacyBlob();
    clearMemory();
    final prefs = await prefsWith(blob);
    final storage = await openDb();

    storage.crash = true;
    await expectLater(
      LegacyMigration(prefs: prefs, storage: storage).run(),
      throwsStateError,
    );
    expect(await storage.db.sessionsDao.countActiveSessions(), 0);
    expect(await storage.readMeta(LegacyMigration.markerKey), isNull);
    expect(prefs.getString(SharedPrefsStorage.dataKey), blob);
    await storage.close();

    // Next launch: the migration runs again and completes, without duplicates.
    final retry = await openDb();
    final result = await LegacyMigration(prefs: prefs, storage: retry).run();
    expect(result.status, LegacyMigrationStatus.migrated);
    expect(await retry.db.select(retry.db.workoutSessions).get(),
        hasLength(DemoDataService.defaultSessionCount));
    await retry.close();
  });

  test('records already in SQLite are never overwritten', () async {
    final blob = legacyBlob();
    final legacySession = sessions.getAllSessions().first;
    clearMemory();

    final storage = await openDb();
    final mine = WorkoutSession(
      id: legacySession.id,
      date: legacySession.date,
      weekday: legacySession.weekday,
      workoutName: legacySession.workoutName,
      exerciseSets: const {},
    );
    await storage.load();
    await storage.save(AppSnapshot(sessions: [mine]));

    final result =
        await LegacyMigration(prefs: await prefsWith(blob), storage: storage)
            .run();
    expect(result.status, LegacyMigrationStatus.migrated);
    expect(result.conflicts, greaterThanOrEqualTo(1));

    final stored = (await storage.load()).sessions;
    expect(stored, hasLength(DemoDataService.defaultSessionCount));
    expect(
      stored.firstWhere((s) => s.id == mine.id).exerciseSets,
      isEmpty,
      reason: 'the SQLite version was kept',
    );
    await storage.close();
  });

  test('unreadable earlier data is kept untouched, not migrated', () async {
    const broken = '{"sessions": [ {"id": "x"';
    final prefs = await prefsWith(broken);
    final storage = await openDb();

    final result = await LegacyMigration(prefs: prefs, storage: storage).run();
    expect(result.status, LegacyMigrationStatus.skippedUnreadable);
    expect(File(result.backupPath!).readAsStringSync(), broken);
    expect(prefs.getString(SharedPrefsStorage.dataKey), broken);
    expect(await storage.db.sessionsDao.countActiveSessions(), 0);
    await storage.close();
  });

  test('with no earlier data there is nothing to move', () async {
    final prefs = await prefsWith(null);
    final storage = await openDb();
    final result = await LegacyMigration(prefs: prefs, storage: storage).run();
    expect(result.status, LegacyMigrationStatus.notNeeded);
    expect(await storage.readMeta(LegacyMigration.markerKey), isNotNull);
    expect(backups.existsSync(), isFalse);
    await storage.close();
  });
}

/// Everything the Progress tab, PR tracking and Today's suggestions derive
/// from history, as one comparable string.
String _analyticsFingerprint() {
  final repo = InMemoryWorkoutSessionRepository.instance;
  final all = repo.getAllSessions();
  final analytics = TrainingAnalytics.from(
    all,
    today: DateTime(2026, 11, 12),
    restWeekdays: WorkoutSchedule.restWeekdays,
  );
  final suggestions = [
    for (var d = 0; d < 7; d++)
      for (final e in WorkoutSchedule.getWorkoutForDate(
              DateTime(2026, 11, 12 + d))
          .exercises)
        ProgressionSuggestionService.instance
            .compareExerciseHistory(
              exerciseName: e.name,
              workoutName:
                  WorkoutSchedule.getWorkoutForDate(DateTime(2026, 11, 12 + d))
                      .title,
              weekday: DateTime(2026, 11, 12 + d).weekday,
              currentDate: DateTime(2026, 11, 12 + d),
              sessionRepository: repo,
            )
            .toString(),
  ];
  return jsonEncode({
    'streak': analytics.currentStreak,
    'longest': analytics.longestStreak,
    'total': analytics.totalWorkouts,
    'last30': analytics.workoutsLast30Days,
    'volume30': analytics.volumeLast30Days,
    'weeks': [for (final w in analytics.weeks) '${w.weekStart} ${w.volume}'],
    'gains': [
      for (final g in analytics.topGains)
        '${g.exerciseName} ${g.first1RM} ${g.latest1RM}',
    ],
    'prs': [
      for (final a in InMemoryAchievementRepository.instance.getAllAchievements())
        a.toJson(),
    ],
    'suggestions': suggestions,
  });
}
