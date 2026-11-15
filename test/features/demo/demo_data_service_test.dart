import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/app.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/progression_suggestion.dart';
import 'package:workout_tracker/features/workouts/domain/services/progression_suggestion_service.dart';

void main() {
  final sessions = InMemoryWorkoutSessionRepository.instance;
  final achievements = InMemoryAchievementRepository.instance;
  final bodyweights = InMemoryBodyweightRepository.instance;
  final logs = InMemoryLogRepository.instance;

  // Thursday, Nov 12 2026.
  final today = DateTime(2026, 11, 12);

  void clearAll() {
    sessions.clear();
    achievements.clear();
    bodyweights.clear();
    logs.clear();
  }

  setUp(clearAll);
  tearDown(clearAll);

  group('DemoDataService.loadSampleData', () {
    test('creates one scheduled session per day for the 8 weeks before today',
        () {
      final created = DemoDataService.instance.loadSampleData(today: today);

      expect(created, DemoDataService.defaultDays);
      final all = sessions.getAllSessions();
      expect(all, hasLength(DemoDataService.defaultDays));

      final expectedDates = {
        for (var d = 1; d <= DemoDataService.defaultDays; d++)
          DateTime(today.year, today.month, today.day - d),
      };
      expect(all.map((s) => s.date).toSet(), expectedDates);

      for (final session in all) {
        final scheduled = WorkoutSchedule.getWorkoutForDate(session.date);
        expect(session.workoutName, scheduled.title);
        expect(session.weekday, session.date.weekday);
        expect(session.totalSets, greaterThan(0));
      }

      // Each weekday appears once per week.
      for (var weekday = 1; weekday <= 7; weekday++) {
        expect(
          all.where((s) => s.weekday == weekday),
          hasLength(DemoDataService.defaultDays ~/ 7),
        );
      }
    });

    test('leaves today empty', () {
      DemoDataService.instance.loadSampleData(today: today);

      final todayWorkout = WorkoutSchedule.getWorkoutForDate(today);
      expect(
        sessions.getCurrentSessionForDate(
          workoutName: todayWorkout.title,
          weekday: todayWorkout.weekday,
          date: today,
        ),
        isNull,
      );
      expect(bodyweights.getWeightForDate(today), isNull);
      for (final exercise in todayWorkout.exercises) {
        expect(logs.getSetsForExercise(exercise.name), isEmpty);
      }
    });

    test('every generated set is valid', () {
      DemoDataService.instance.loadSampleData(today: today);

      final allSets = <WorkoutSet>[
        for (final session in sessions.getAllSessions())
          for (final sets in session.exerciseSets.values) ...sets,
      ];
      expect(allSets, isNotEmpty);
      for (final set in allSets) {
        expect(set.reps, greaterThan(0), reason: '$set');
        expect(set.weightKg, greaterThanOrEqualTo(0), reason: '$set');
        expect(set.hasValidEffortBreakdown, isTrue, reason: '$set');
      }
      expect(allSets.map((s) => s.id).toSet(), hasLength(allSets.length));
    });

    test('only schedules exercises from the matching workout', () {
      DemoDataService.instance.loadSampleData(today: today);

      for (final session in sessions.getAllSessions()) {
        final scheduledNames = WorkoutSchedule.getWorkoutForDate(session.date)
            .exercises
            .map((e) => e.name)
            .toSet();
        expect(scheduledNames.containsAll(session.exercises), isTrue);
      }
    });

    test('records a daily bodyweight within a realistic range', () {
      DemoDataService.instance.loadSampleData(today: today);

      for (var d = 1; d <= DemoDataService.defaultDays; d++) {
        final weight = bodyweights
            .getWeightForDate(DateTime(today.year, today.month, today.day - d));
        expect(weight, isNotNull);
        expect(weight, inInclusiveRange(70.0, 73.0));
      }
    });

    test('progressive overload produces personal records', () {
      DemoDataService.instance.loadSampleData(today: today);

      final prs = achievements.getAllAchievements();
      expect(prs, isNotEmpty);
      final firstDay = DateTime(today.year, today.month, today.day - DemoDataService.defaultDays);
      for (final pr in prs) {
        expect(pr.date.isAfter(firstDay), isTrue, reason: '$pr');
        expect(pr.date.isBefore(today), isTrue, reason: '$pr');
      }
    });

    test('next week shows increase, maintain and reduce suggestions', () {
      DemoDataService.instance.loadSampleData(today: today);

      final trends = <ProgressionTrend>{};
      for (var d = 0; d < 7; d++) {
        final date = DateTime(today.year, today.month, today.day + d);
        final workout = WorkoutSchedule.getWorkoutForDate(date);
        for (final exercise in workout.exercises) {
          final comparison =
              ProgressionSuggestionService.instance.compareExerciseHistory(
            exerciseName: exercise.name,
            workoutName: workout.title,
            weekday: workout.weekday,
            currentDate: date,
            sessionRepository: sessions,
          );
          expect(comparison.lastSessionSets, isNotNull,
              reason: '${exercise.name} on ${workout.dayName}');
          trends.add(comparison.suggestion.trend);
        }
      }

      expect(
        trends,
        containsAll(const [
          ProgressionTrend.increase,
          ProgressionTrend.maintain,
          ProgressionTrend.reduce,
        ]),
      );
      expect(trends, isNot(contains(ProgressionTrend.none)));
    });

    test('loading twice replaces data instead of duplicating it', () {
      DemoDataService.instance.loadSampleData(today: today);
      final prCount = achievements.getAllAchievements().length;

      DemoDataService.instance.loadSampleData(today: today);

      expect(sessions.getAllSessions(), hasLength(DemoDataService.defaultDays));
      expect(achievements.getAllAchievements(), hasLength(prCount));
    });

    test('replaces in-progress logged sets and notifies listeners', () {
      logs.addSet(
        'Deadlift',
        const WorkoutSet(
          id: 'x',
          weightKg: 100,
          reps: 5,
          easyReps: 5,
          mediumReps: 0,
          hardReps: 0,
        ),
      );
      final versionBefore = DemoDataService.instance.dataVersion.value;

      DemoDataService.instance.loadSampleData(today: today);

      expect(logs.getSetsForExercise('Deadlift'), isEmpty);
      expect(
        DemoDataService.instance.dataVersion.value,
        greaterThan(versionBefore),
      );
    });
  });

  group('DemoDataService.clearAllData', () {
    test('removes every workout, PR and bodyweight entry', () {
      DemoDataService.instance.loadSampleData(today: today);
      final versionBefore = DemoDataService.instance.dataVersion.value;

      DemoDataService.instance.clearAllData();

      expect(sessions.getAllSessions(), isEmpty);
      expect(achievements.getAllAchievements(), isEmpty);
      expect(
        bodyweights.getWeightForDate(
          DateTime(today.year, today.month, today.day - 1),
        ),
        isNull,
      );
      expect(
        DemoDataService.instance.dataVersion.value,
        greaterThan(versionBefore),
      );
    });
  });

  group('Settings sample data controls', () {
    testWidgets('loading sample data refreshes the Today tab', (tester) async {
      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();

      // No history before loading.
      expect(find.text('No previous data'), findsWidgets);

      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      final loadButton = find.text('Load sample data');
      await tester.ensureVisible(loadButton);
      await tester.tap(loadButton);
      await tester.pumpAndSettle();

      expect(find.text('Load sample data?'), findsOneWidget);
      await tester.tap(find.text('Load'));
      await tester.pumpAndSettle();

      expect(sessions.getAllSessions(), hasLength(DemoDataService.defaultDays));
      expect(find.textContaining('Loaded ${DemoDataService.defaultDays} sample workouts'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.fitness_center_outlined));
      await tester.pumpAndSettle();

      // Today now compares against the sample sessions.
      expect(find.text('No previous data'), findsNothing);
      expect(find.textContaining('Last: '), findsWidgets);
    });

    testWidgets('cancelling the dialog keeps existing data', (tester) async {
      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      final loadButton = find.text('Load sample data');
      await tester.ensureVisible(loadButton);
      await tester.tap(loadButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(sessions.getAllSessions(), isEmpty);
    });

    testWidgets('clear all data empties the app', (tester) async {
      DemoDataService.instance.loadSampleData();

      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      final clearButton = find.text('Clear all data');
      await tester.ensureVisible(clearButton);
      await tester.tap(clearButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      expect(sessions.getAllSessions(), isEmpty);
      expect(find.text('All data cleared.'), findsOneWidget);
    });
  });
}
