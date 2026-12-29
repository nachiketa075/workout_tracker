import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/database/app_database.dart';
import 'package:workout_tracker/core/database/daos/plan_dao.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/persistence/storage/drift_storage.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/services/personal_record_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/exercise_equipment.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/domain/services/equipment_preferences.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/daily_workout.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

/// Days of the previous plan that held exercises this update removes,
/// renames or moves.
const _previousPlan = [
  DailyWorkout(
    weekday: DateTime.monday,
    dayName: 'Monday',
    title: 'Back + Forearms',
    exercises: [
      Exercise(name: 'Chest-Supported Dumbbell Row', targetMuscle: 'Mid Back'),
    ],
  ),
  DailyWorkout(
    weekday: DateTime.thursday,
    dayName: 'Thursday',
    title: 'Legs + Abs',
    previousTitles: ['Legs'],
    exercises: [
      Exercise(name: 'Seated / Lying Leg Curl', targetMuscle: 'Hamstrings'),
      Exercise(name: 'Hanging Leg Raise', targetMuscle: 'Abs'),
    ],
  ),
  DailyWorkout(
    weekday: DateTime.friday,
    dayName: 'Friday',
    title: 'Back + Shoulders + Abs',
    previousTitles: ['Back + Rear Delts'],
    exercises: [
      Exercise(name: 'Chest-Supported T-Bar Row', targetMuscle: 'Mid Back'),
      Exercise(name: 'Neutral-Grip Lat Pulldown', targetMuscle: 'Lats'),
      Exercise(name: 'Pull-Ups', targetMuscle: 'Lats / Upper Back'),
      Exercise(
        name: 'Seated Dumbbell Shoulder Press',
        targetMuscle: 'Front Delts',
      ),
      Exercise(name: 'Hanging Leg Raise', targetMuscle: 'Abs'),
    ],
  ),
  DailyWorkout(
    weekday: DateTime.saturday,
    dayName: 'Saturday',
    title: 'Chest + Shoulders',
    exercises: [
      Exercise(name: 'Reverse Pec Deck', targetMuscle: 'Rear Delts'),
      Exercise(name: 'Machine Shoulder Press', targetMuscle: 'Front Delts'),
    ],
  ),
];

/// The plan this update replaces: the exercises it drops, and Push-Ups and
/// Pull-Ups, which were optional every day.
const _planBeforeThisUpdate = [
  DailyWorkout(
    weekday: DateTime.monday,
    dayName: 'Monday',
    title: 'Back + Forearms',
    exercises: [
      Exercise(name: 'Straight-Arm Pulldown', targetMuscle: 'Lats'),
      Exercise(name: 'Push-Ups', targetMuscle: 'Chest', isOptional: true),
      Exercise(
        name: 'Pull-Ups',
        targetMuscle: 'Lats / Upper Back',
        isOptional: true,
      ),
    ],
  ),
  DailyWorkout(
    weekday: DateTime.tuesday,
    dayName: 'Tuesday',
    title: 'Chest + Shoulders',
    exercises: [
      Exercise(name: 'Decline Dumbbell Press', targetMuscle: 'Lower Chest'),
      Exercise(name: 'Pec Deck Fly', targetMuscle: 'Overall Chest'),
      Exercise(name: 'Smith Machine Shoulder Press', targetMuscle: 'Front Delts'),
    ],
  ),
  DailyWorkout(
    weekday: DateTime.wednesday,
    dayName: 'Wednesday',
    title: 'Biceps + Triceps',
    exercises: [
      Exercise(name: 'Preacher Curl', targetMuscle: 'Biceps'),
      Exercise(name: 'Lying Dumbbell Triceps Extension', targetMuscle: 'Triceps'),
    ],
  ),
  DailyWorkout(
    weekday: DateTime.thursday,
    dayName: 'Thursday',
    title: 'Legs',
    previousTitles: ['Legs + Abs'],
    exercises: [Exercise(name: 'Leg Extension', targetMuscle: 'Quads')],
  ),
  DailyWorkout(
    weekday: DateTime.friday,
    dayName: 'Friday',
    title: 'Back + Rear Delts',
    previousTitles: ['Back + Shoulders + Abs'],
    exercises: [
      Exercise(name: 'Lat Pulldown', targetMuscle: 'Lats'),
      Exercise(name: 'Reverse Pec Deck', targetMuscle: 'Rear Delts'),
    ],
  ),
  DailyWorkout(
    weekday: DateTime.saturday,
    dayName: 'Saturday',
    title: 'Chest + Shoulders',
    exercises: [
      Exercise(name: 'Flat Dumbbell Press', targetMuscle: 'Mid Chest'),
      Exercise(name: 'Push-Ups', targetMuscle: 'Chest', isOptional: true),
    ],
  ),
];

/// Exercises the previous plan had and this one drops.
const _droppedByThisUpdate = [
  'Straight-Arm Pulldown',
  'Decline Dumbbell Press',
  'Pec Deck Fly',
  'Smith Machine Shoulder Press',
  'Preacher Curl',
  'Lying Dumbbell Triceps Extension',
  'Leg Extension',
  'Reverse Pec Deck',
  'Flat Dumbbell Press',
];

WorkoutSet _set(String id, double kg, int reps) => WorkoutSet(
  id: id,
  weightKg: kg,
  reps: reps,
  easyReps: reps - 2,
  mediumReps: 1,
  hardReps: 1,
);

WorkoutSession _session(
  DateTime date,
  String workoutName,
  Map<String, List<WorkoutSet>> sets,
) => WorkoutSession(
  id: WorkoutSession.sessionIdFor(date, date.weekday),
  date: date,
  weekday: date.weekday,
  workoutName: workoutName,
  exerciseSets: sets,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = PersistenceService.instance;
  final sessions = InMemoryWorkoutSessionRepository.instance;
  final records = InMemoryAchievementRepository.instance;
  final logs = InMemoryLogRepository.instance;
  final bodyweight = InMemoryBodyweightRepository.instance;
  final prefs = EquipmentPreferences.instance;

  late Directory dir;
  late File file;

  void clearMemory() {
    sessions.clear();
    records.clear();
    logs.clear();
    bodyweight.clear();
    prefs.resetForTest();
  }

  setUp(() async {
    await service.shutdownForTest();
    clearMemory();
    dir = await Directory.systemTemp.createTemp('plan_update_test');
    file = File('${dir.path}/workout_tracker.sqlite');
  });
  tearDown(() async {
    await service.shutdownForTest();
    clearMemory();
    await dir.delete(recursive: true);
  });

  /// Opens the app's storage; opening syncs the current plan.
  Future<AppDatabase> launch() async {
    await service.shutdownForTest();
    clearMemory();
    final db = AppDatabase(NativeDatabase(file));
    final storage = DriftStorage(
      db,
      backupDirectory: () async => Directory('${dir.path}/backups'),
    );
    await storage.open();
    await service.init(storage: storage);
    return db;
  }

  /// Everything the plan update must leave alone, as comparable JSON.
  String userData() => jsonEncode({
    'sessions': [for (final s in sessions.getAllSessions()) s.toJson()],
    'records': [for (final a in records.getAllInInsertionOrder()) a.toJson()],
    'drafts': {
      for (final e in logs.getAllSets().entries)
        e.key: [for (final s in e.value) s.toJson()],
    },
    'bodyweight': [
      for (final e in bodyweight.getAllEntries()) '${e.date} ${e.weightKg}',
    ],
    'defaultBar': prefs.defaultBarWeightKg,
  });

  test(
    'the new plan leaves history, records, drafts and settings untouched',
    () async {
      // History logged while the previous plan was in use.
      await launch();
      final history = [
        _session(DateTime(2026, 11, 6), 'Back + Rear Delts', {
          'Chest-Supported T-Bar Row': [_set('f1', 40, 10)],
          'Neutral-Grip Lat Pulldown': [_set('f2', 50, 10)],
        }),
        _session(DateTime(2026, 11, 9), 'Back + Forearms', {
          'Chest-Supported Dumbbell Row': [_set('m1', 22, 10)],
        }),
        _session(DateTime(2026, 11, 12), 'Legs + Abs', {
          'Seated / Lying Leg Curl': [_set('t1', 35, 12)],
          'Hanging Leg Raise': [_set('t2', 0, 12)],
        }),
        _session(DateTime(2026, 11, 13), 'Back + Rear Delts', {
          'Chest-Supported T-Bar Row': [_set('f3', 45, 10)],
          'Neutral-Grip Lat Pulldown': [_set('f4', 55, 10)],
        }),
        _session(DateTime(2026, 11, 14), 'Chest + Shoulders', {
          'Reverse Pec Deck': [_set('s1', 30, 15)],
          'Machine Shoulder Press': [_set('s2', 35, 10)],
        }),
        // Logged while Friday briefly carried shoulders and abs.
        _session(DateTime(2026, 11, 20), 'Back + Shoulders + Abs', {
          'Pull-Ups': [_set('f5', 0, 6)],
          'Seated Dumbbell Shoulder Press': [_set('f6', 16, 10)],
          'Hanging Leg Raise': [_set('f7', 0, 12)],
        }),
      ];
      for (final session in history) {
        sessions.saveSession(session);
        PersonalRecordService.instance.evaluateAndRecordSessionPRs(
          completedSession: session,
          sessionRepository: sessions,
          achievementRepository: records,
        );
      }
      expect(
        records.getAchievementsForSession(history[3].id),
        isNotEmpty,
        reason: 'records exist for removed exercises',
      );
      logs.addSet('Neutral-Grip Lat Pulldown', _set('draft', 57.5, 8));
      bodyweight.setBodyweight(DateTime(2026, 11, 13), 72.5);
      prefs.setDefaultBarWeight(20);
      await service.saveNow();
      final before = userData();
      await service.shutdownForTest();

      // The device still has the previous plan stored.
      final old = AppDatabase(NativeDatabase(file));
      await old.planDao.sync(_previousPlan, DateTime(2026, 11, 15));
      final oldNames = [
        for (final day in await old.planDao.export())
          for (final e in day['exercises'] as List) (e as Map)['name'],
      ];
      expect(oldNames, contains('Neutral-Grip Lat Pulldown'));
      await old.close();

      // Starting the updated app syncs the new plan…
      final db = await launch();
      final planNames = {
        for (final day in await db.planDao.export())
          for (final e in day['exercises'] as List) (e as Map)['name'],
      };
      expect(planNames, {
        for (final day in WorkoutSchedule.weeklySchedule)
          for (final e in day.exercises) e.name,
      });
      expect(planNames, isNot(contains('Neutral-Grip Lat Pulldown')));
      for (final dropped in [
        'Seated Dumbbell Shoulder Press',
        'Machine Shoulder Press',
        'Hanging Leg Raise',
      ]) {
        expect(planNames, isNot(contains(dropped)), reason: dropped);
      }

      // …and every logged set, record, draft and setting is unchanged.
      expect(userData(), before);
      expect(sessions.getSessionById(history[3].id)!.exercises, [
        'Chest-Supported T-Bar Row',
        'Neutral-Grip Lat Pulldown',
      ]);
      expect(
        logs.getSetsForExercise('Neutral-Grip Lat Pulldown'),
        hasLength(1),
      );
      // Sessions holding exercises the new plan dropped keep every set.
      expect(sessions.getSessionById(history.last.id)!.exerciseSets, {
        'Pull-Ups': anything,
        'Seated Dumbbell Shoulder Press': anything,
        'Hanging Leg Raise': anything,
      });
      expect(
        sessions
            .getSessionById(history[4].id)!
            .exerciseSets['Machine Shoulder Press']!
            .single
            .weightKg,
        35,
      );
    },
  );

  test(
    "this update's dropped exercises keep their history, records and drafts",
    () async {
      await launch();
      final history = [
        _session(DateTime(2026, 12, 14), 'Back + Forearms', {
          'Straight-Arm Pulldown': [_set('a1', 20, 12)],
          'Pull-Ups': [_set('a2', 0, 5)],
        }),
        _session(DateTime(2026, 12, 15), 'Chest + Shoulders', {
          'Decline Dumbbell Press': [_set('b1', 22, 10)],
          'Pec Deck Fly': [_set('b2', 40, 12)],
          'Smith Machine Shoulder Press': [_set('b3', 30, 10)],
        }),
        _session(DateTime(2026, 12, 16), 'Biceps + Triceps', {
          'Preacher Curl — Barbell': [_set('c1', 25, 10)],
          'Preacher Curl — Dumbbell': [_set('c2', 12, 10)],
          'Lying Dumbbell Triceps Extension': [_set('c3', 12, 12)],
        }),
        _session(DateTime(2026, 12, 17), 'Legs', {
          'Leg Extension': [_set('d1', 45, 12)],
        }),
        _session(DateTime(2026, 12, 18), 'Back + Rear Delts', {
          'Lat Pulldown': [_set('e1', 50, 10)],
          'Reverse Pec Deck': [_set('e2', 30, 15)],
        }),
        _session(DateTime(2026, 12, 19), 'Chest + Shoulders', {
          'Flat Dumbbell Press': [_set('f1', 24, 10)],
          'Push-Ups': [_set('f2', 0, 15)],
        }),
        // A heavier week, so the dropped exercises hold personal records.
        _session(DateTime(2026, 12, 21), 'Back + Forearms', {
          'Straight-Arm Pulldown': [_set('a3', 22.5, 12)],
        }),
        _session(DateTime(2026, 12, 23), 'Biceps + Triceps', {
          'Preacher Curl — Barbell': [_set('c4', 27.5, 10)],
        }),
        _session(DateTime(2026, 12, 24), 'Legs', {
          'Leg Extension': [_set('d2', 50, 12)],
        }),
        _session(DateTime(2026, 12, 25), 'Back + Rear Delts', {
          'Reverse Pec Deck': [_set('e3', 35, 15)],
        }),
      ];
      for (final session in history) {
        sessions.saveSession(session);
        PersonalRecordService.instance.evaluateAndRecordSessionPRs(
          completedSession: session,
          sessionRepository: sessions,
          achievementRepository: records,
        );
      }
      logs.addSet('Reverse Pec Deck', _set('draft', 37.5, 12));
      bodyweight.setBodyweight(DateTime(2026, 12, 19), 71.8);
      prefs.setDefaultBarWeight(15);
      await service.saveNow();
      final before = userData();
      final recordedBefore = {
        for (final a in records.getAllInInsertionOrder()) a.exerciseName,
      };
      for (final name in [
        'Straight-Arm Pulldown',
        'Leg Extension',
        'Reverse Pec Deck',
        'Preacher Curl — Barbell',
      ]) {
        expect(recordedBefore, contains(name), reason: 'records for $name');
      }
      await service.shutdownForTest();

      // The device still has the previous plan stored.
      final old = AppDatabase(NativeDatabase(file));
      await old.planDao.sync(_planBeforeThisUpdate, DateTime(2026, 12, 26));
      await old.close();

      // Starting the updated app syncs the new plan…
      final db = await launch();
      final rows = await db.select(db.planExercises).get();
      for (final name in _droppedByThisUpdate) {
        final dropped = rows.where((r) => r.exerciseName == name).toList();
        expect(dropped, isNotEmpty, reason: '$name rows are kept');
        expect(dropped.every((r) => r.deletedAt != null), isTrue,
            reason: '$name is soft-deleted, not removed');
      }
      PlanExerciseRow live(int weekday, String name) => rows.singleWhere(
            (r) => r.id == PlanDao.exerciseIdFor(weekday, name),
          );
      expect(live(DateTime.monday, 'Pull-Ups').isOptional, isFalse);
      expect(live(DateTime.monday, 'Pull-Ups').deletedAt, isNull);
      expect(live(DateTime.saturday, 'Push-Ups').isOptional, isFalse);
      expect(live(DateTime.saturday, 'Push-Ups').deletedAt, isNull);

      // …and every logged set, record, draft and setting is unchanged.
      expect(userData(), before);
      expect(
        sessions.getSessionById(history[2].id)!.exerciseSets.keys,
        unorderedEquals([
          'Preacher Curl — Barbell',
          'Preacher Curl — Dumbbell',
          'Lying Dumbbell Triceps Extension',
        ]),
      );
      expect(logs.getSetsForExercise('Reverse Pec Deck'), hasLength(1));
      // Preacher Curl history stays split by equipment.
      expect(ExerciseEquipment.splitsHistory('Preacher Curl'), isTrue);
      expect(
        ExerciseEquipment.historyName(
          'Preacher Curl',
          ExerciseEquipment.barbell,
        ),
        'Preacher Curl — Barbell',
      );
      expect(ExerciseEquipment.exerciseNameOf('Preacher Curl — Dumbbell'),
          'Preacher Curl');
    },
  );

  test('repeated launches keep one row per plan exercise', () async {
    // The stored plan as (weekday, name) pairs, in order.
    Future<List<String>> storedPlan(AppDatabase db) async => [
      for (final day in await db.planDao.export())
        for (final e in day['exercises'] as List)
          '${day['weekday']}:${(e as Map)['name']}',
    ];

    final first = await launch();
    final after1 = await storedPlan(first);
    await first.close();

    // Two more launches must not add, duplicate or drop anything.
    final second = await launch();
    await second.close();
    final third = await launch();
    final after3 = await storedPlan(third);

    expect(after3, after1, reason: 'plan sync is idempotent');
    expect(after3.toSet(), hasLength(after3.length), reason: 'no duplicates');
    expect(after3, hasLength(WorkoutSchedule.weeklySchedule
        .fold<int>(0, (n, d) => n + d.exercises.length)));
    final live = (await third.select(third.planExercises).get())
        .where((r) => r.deletedAt == null)
        .toList();
    expect(live.map((r) => r.id).toSet(), hasLength(live.length));
    expect(await third.select(third.planDays).get(), hasLength(7));
    await third.close();
  });

  test('renamed days still match their earlier sessions', () {
    for (final (weekday, oldTitle) in [
      (DateTime.thursday, 'Legs + Abs'),
      (DateTime.friday, 'Back + Shoulders + Abs'),
    ]) {
      final day = WorkoutSchedule.getWorkoutForWeekday(weekday);
      expect(day.previousTitles, contains(oldTitle), reason: day.dayName);
    }
  });
}
