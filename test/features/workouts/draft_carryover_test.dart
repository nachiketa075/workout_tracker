import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';
import 'package:workout_tracker/features/workouts/domain/services/draft_carryover.dart';

/// A set logged at [at], with the ID the logging screen gives it.
WorkoutSet setLoggedAt(DateTime at, {double weightKg = 100, int reps = 5}) =>
    WorkoutSet(
      id: WorkoutSet.newId(now: at),
      weightKg: weightKg,
      reps: reps,
      easyReps: 0,
      mediumReps: reps,
      hardReps: 0,
    );

void main() {
  final logs = InMemoryLogRepository.instance;
  final sessions = InMemoryWorkoutSessionRepository.instance;

  setUp(() {
    logs.clear();
    sessions.clear();
    InMemoryAchievementRepository.instance.clear();
  });

  group('WorkoutSet.loggedAt', () {
    test('reads back the time a new ID was made at', () {
      final at = DateTime(2026, 11, 9, 18, 30);
      expect(setLoggedAt(at).loggedAt, at);
    });

    test('is null for IDs that are not a logging time', () {
      for (final id in ['s1', 'dl-today', '12', '']) {
        final set = WorkoutSet(
          id: id,
          weightKg: 0,
          reps: 1,
          easyReps: 1,
          mediumReps: 0,
          hardReps: 0,
        );
        expect(set.loggedAt, isNull, reason: id);
      }
    });
  });

  group('InMemoryLogRepository.takeSetsLoggedBefore', () {
    test('removes only sets from earlier days, grouped by day', () {
      final lastMonday = setLoggedAt(DateTime(2026, 11, 2, 18));
      final yesterday = setLoggedAt(DateTime(2026, 11, 8, 23, 59));
      final today = setLoggedAt(DateTime(2026, 11, 9, 0, 1));
      const unknownDay = WorkoutSet(
        id: 'sample-1',
        weightKg: 50,
        reps: 8,
        easyReps: 8,
        mediumReps: 0,
        hardReps: 0,
      );
      logs
        ..addSet('Deadlift', lastMonday)
        ..addSet('Deadlift', today)
        ..addSet('Push-Ups', yesterday)
        ..addSet('Wrist Curl', unknownDay);

      final taken = logs.takeSetsLoggedBefore(DateTime(2026, 11, 9, 12));

      expect(taken.map((t) => t.day), [
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 8),
      ]);
      expect(taken.first.sets, {
        'Deadlift': [lastMonday],
      });
      expect(taken.last.sets, {
        'Push-Ups': [yesterday],
      });
      expect(logs.getAllSets(), {
        'Deadlift': [today],
        'Wrist Curl': [unknownDay],
      });
    });

    test('takes nothing when everything was logged today', () {
      logs.addSet('Deadlift', setLoggedAt(DateTime(2026, 11, 9, 7)));
      expect(logs.takeSetsLoggedBefore(DateTime(2026, 11, 9)), isEmpty);
      expect(logs.getSetsForExercise('Deadlift'), hasLength(1));
    });
  });

  test('removeSets drops the sets with those IDs only', () {
    final a = setLoggedAt(DateTime(2026, 11, 9, 7));
    final b = setLoggedAt(DateTime(2026, 11, 9, 8));
    logs
      ..addSet('Deadlift', a)
      ..addSet('Deadlift', b);

    logs.removeSets({a.id});

    expect(logs.getSetsForExercise('Deadlift'), [b]);
  });

  group('DraftCarryover.run', () {
    final today = DateTime(2026, 11, 9); // Monday

    test('does nothing when only today\'s sets are logged', () {
      logs.addSet('Deadlift', setLoggedAt(DateTime(2026, 11, 9, 7)));

      expect(DraftCarryover.run(today: today), isEmpty);
      expect(sessions.getAllSessions(), isEmpty);
      expect(logs.getSetsForExercise('Deadlift'), hasLength(1));
    });

    test('sets already saved with their own day are not saved again', () {
      final done = setLoggedAt(DateTime(2026, 11, 2, 18));
      final lastWeek = WorkoutSession(
        id: WorkoutSession.sessionIdFor(DateTime(2026, 11, 2), 1),
        date: DateTime(2026, 11, 2),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': [done],
        },
      );
      sessions.saveSession(lastWeek);
      logs.addSet('Deadlift', done);

      expect(DraftCarryover.run(today: today), isEmpty);
      expect(logs.getAllSets(), isEmpty, reason: 'no longer today\'s work');
      expect(sessions.getAllSessions().single, lastWeek);
    });

    test('sets logged after completing are added to that day\'s workout', () {
      final done = setLoggedAt(DateTime(2026, 11, 2, 18));
      final extra = setLoggedAt(DateTime(2026, 11, 2, 18, 20), reps: 12);
      sessions.saveSession(
        WorkoutSession(
          id: WorkoutSession.sessionIdFor(DateTime(2026, 11, 2), 1),
          date: DateTime(2026, 11, 2),
          weekday: DateTime.monday,
          workoutName: 'Back + Forearms',
          exerciseSets: {
            'Deadlift': [done],
          },
        ),
      );
      logs
        ..addSet('Deadlift', done)
        ..addSet('Push-Ups', extra);

      final moved = DraftCarryover.run(today: today);

      expect(moved, hasLength(1));
      expect(moved.single.day, DateTime(2026, 11, 2));
      expect(moved.single.setCount, 1);
      expect(moved.single.createdWorkout, isFalse);
      final saved = sessions.getAllSessions().single;
      expect(saved.exerciseSets['Deadlift'], [done]);
      expect(saved.exerciseSets['Push-Ups'], [extra]);
      expect(logs.getAllSets(), isEmpty);
    });

    test('a day whose workout was never completed gets it saved as-is', () {
      // Two of the planned exercises were done on Wednesday, the rest
      // skipped, and "Complete Workout" was never tapped.
      final curl = setLoggedAt(DateTime(2026, 11, 4, 19));
      logs.addSet('Barbell Curl', curl);

      final moved = DraftCarryover.run(today: DateTime(2026, 11, 5));

      expect(moved.single.createdWorkout, isTrue);
      expect(moved.single.setCount, 1);
      final saved = sessions.getAllSessions().single;
      expect(saved.date, DateTime(2026, 11, 4));
      expect(saved.weekday, DateTime.wednesday);
      expect(saved.workoutName, 'Biceps + Triceps');
      expect(saved.totalSets, 1);
      expect(saved.setIds, {curl.id});
    });
  });
}
