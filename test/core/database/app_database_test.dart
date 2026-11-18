import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/database/app_database.dart';
import 'package:workout_tracker/core/persistence/app_snapshot.dart';
import 'package:workout_tracker/core/persistence/storage/drift_storage.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

import 'generated/app_database/generated/schema.dart';

void main() {
  late Directory dir;
  late File file;
  var now = DateTime.utc(2026, 11, 16, 10);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('app_database_test');
    file = File('${dir.path}/workout_tracker.sqlite');
    now = DateTime.utc(2026, 11, 16, 10);
  });
  tearDown(() => dir.delete(recursive: true));

  Future<DriftStorage> open({File? at}) async {
    final storage = DriftStorage(
      AppDatabase(NativeDatabase(at ?? file)),
      backupDirectory: () async => Directory('${dir.path}/backups'),
      clock: () => now,
    );
    await storage.open();
    return storage;
  }

  const set1 = WorkoutSet(
    id: 'a',
    weightKg: 60,
    reps: 8,
    easyReps: 4,
    mediumReps: 3,
    hardReps: 1,
  );
  const set2 = WorkoutSet(
    id: 'b',
    weightKg: 62.5,
    reps: 6,
    easyReps: 0,
    mediumReps: 4,
    hardReps: 2,
  );

  WorkoutSession session(List<WorkoutSet> sets, {String id = 'session-1'}) =>
      WorkoutSession(
        id: id,
        date: DateTime(2026, 11, 10),
        weekday: 2,
        workoutName: 'Chest + Shoulders',
        exerciseSets: {'Flat Bench Press': sets},
      );

  group('First launch', () {
    test('creates every table, the current schema and the weekly plan',
        () async {
      final storage = await open();
      final db = storage.db;

      final tables = (await db
              .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'table'")
              .get())
          .map((r) => r.read<String>('name'))
          .toSet();
      expect(
        tables,
        containsAll([
          'workout_sessions',
          'session_exercises',
          'session_sets',
          'draft_sets',
          'personal_records',
          'bodyweight_entries',
          'app_settings',
          'plan_days',
          'plan_exercises',
          'app_meta',
        ]),
      );
      final version =
          await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'),
          AppDatabase.currentSchemaVersion);

      expect(await db.select(db.planDays).get(), hasLength(7));
      final planExercises = WorkoutSchedule.weeklySchedule
          .fold<int>(0, (n, d) => n + d.exercises.length);
      expect(await db.select(db.planExercises).get(), hasLength(planExercises));
      expect(await db.sessionsDao.countActiveSessions(), 0);

      final snapshot = await storage.load();
      expect(snapshot.isEmpty, isTrue);
      await storage.close();
    });

    test('the schema matches the committed schema snapshot', () async {
      const version = AppDatabase.currentSchemaVersion;
      final verifier = SchemaVerifier(GeneratedHelper());
      final db = AppDatabase((await verifier.startAt(version)).executor);
      await verifier.migrateAndValidate(db, version);
      await db.close();
    });

    test('reopening keeps one copy of the plan and syncs plan changes',
        () async {
      var storage = await open();
      await storage.close();
      storage = await open();
      final db = storage.db;
      expect(await db.select(db.planDays).get(), hasLength(7));

      // A plan without Sunday's Pull-Ups: that row is soft-deleted.
      final trimmed = [
        for (final day in WorkoutSchedule.weeklySchedule)
          if (day.weekday != DateTime.sunday) day,
      ];
      await db.planDao.sync(trimmed, now);
      final sundayRows = await (db.select(db.planExercises)
            ..where((e) => e.weekday.equals(DateTime.sunday)))
          .get();
      expect(sundayRows, isNotEmpty);
      expect(sundayRows.every((r) => r.deletedAt != null), isTrue);
      await storage.close();
    });
  });

  group('Saving', () {
    test('edits keep createdAt, bump updatedAt and leave other rows alone',
        () async {
      final storage = await open();
      final db = storage.db;
      await storage.save(AppSnapshot(sessions: [session([set1, set2])]));
      final created = now;

      now = now.add(const Duration(hours: 1));
      await storage.save(AppSnapshot(
        sessions: [session([set1.copyWith(weightKg: 65), set2])],
      ));

      final rows = {
        for (final r in await db.select(db.sessionSets).get()) r.setId: r,
      };
      expect(rows, hasLength(2), reason: 'edited in place, no duplicate');
      expect(rows['a']!.weightKg, 65);
      expect(rows['a']!.createdAt, created);
      expect(rows['a']!.updatedAt, now);
      expect(rows['b']!.updatedAt, created, reason: 'unchanged row untouched');

      // Saving identical data writes nothing.
      now = now.add(const Duration(hours: 1));
      await storage.save(AppSnapshot(
        sessions: [session([set1.copyWith(weightKg: 65), set2])],
      ));
      final session1 = await (db.select(db.workoutSessions)
            ..where((s) => s.id.equals('session-1')))
          .getSingle();
      expect(session1.updatedAt, created.add(const Duration(hours: 1)));
      await storage.close();
    });

    test('deletions are soft deletes and can be undone', () async {
      final storage = await open();
      final db = storage.db;
      await storage.save(AppSnapshot(sessions: [session([set1, set2])]));

      // Delete one set.
      await storage.save(AppSnapshot(sessions: [session([set1])]));
      final setB = await (db.select(db.sessionSets)
            ..where((s) => s.setId.equals('b')))
          .getSingle();
      expect(setB.deletedAt, isNotNull);
      expect((await storage.load()).sessions.single.exerciseSets.values.single,
          [set1]);

      // Delete the whole workout: its exercises and sets go with it.
      await storage.save(const AppSnapshot());
      expect(await db.sessionsDao.countActiveSessions(), 0);
      expect(await db.sessionsDao.countActiveSets(), 0);
      expect(await db.select(db.workoutSessions).get(), hasLength(1),
          reason: 'kept as a deleted row for future sync');

      // Bring it back.
      await storage.save(AppSnapshot(sessions: [session([set1, set2])]));
      expect((await storage.load()).sessions.single.exerciseSets.values.single,
          [set1, set2]);
      expect(await db.select(db.sessionSets).get(), hasLength(2));
      await storage.close();
    });

    test('a failed transaction writes nothing', () async {
      final storage = await open();
      await expectLater(
        storage.saveVerified(
          AppSnapshot(sessions: [session([set1])]),
          verify: () async => throw StateError('crash'),
        ),
        throwsStateError,
      );
      expect(await storage.db.sessionsDao.countActiveSessions(), 0);

      // The next save still writes everything.
      await storage.save(AppSnapshot(sessions: [session([set1])]));
      expect(await storage.db.sessionsDao.countActiveSessions(), 1);
      await storage.close();
    });

    test('data survives closing and reopening the database file', () async {
      var storage = await open();
      await storage.save(AppSnapshot(
        sessions: [session([set1, set2])],
        draftSets: const {
          'Deadlift': [set1],
        },
        preferences: const AppPreferences(restTimerSeconds: 180),
      ));
      await storage.close();

      storage = await open();
      final snapshot = await storage.load();
      expect(snapshot.sessions.single.exerciseSets.values.single, [set1, set2]);
      expect(snapshot.draftSets['Deadlift'], [set1]);
      expect(snapshot.preferences.restTimerSeconds, 180);
      await storage.close();
    });
  });

  group('Schema versions', () {
    test('a database from a newer app version is refused and left untouched',
        () async {
      var storage = await open();
      await storage.save(AppSnapshot(sessions: [session([set1])]));
      await storage.close();

      // Pretend a newer app version upgraded the file.
      final newer = AppDatabase(NativeDatabase(
        file,
        setup: (raw) => raw.execute(
            'PRAGMA user_version = ${AppDatabase.currentSchemaVersion + 1}'),
      ));
      await expectLater(
        newer.customSelect('SELECT 1').get(),
        throwsA(isA<DatabaseTooNewException>()),
      );
      await newer.close();

      // Nothing was changed or deleted.
      final check = AppDatabase(NativeDatabase(
        file,
        setup: (raw) => raw.execute(
            'PRAGMA user_version = ${AppDatabase.currentSchemaVersion}'),
      ));
      expect(await check.sessionsDao.countActiveSessions(), 1);
      await check.close();
    });
  });
}
