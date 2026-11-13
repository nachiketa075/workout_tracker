import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/history/domain/session_comparison.dart';
import 'package:workout_tracker/features/history/presentation/screens/compare_sessions_screen.dart';
import 'package:workout_tracker/features/history/presentation/screens/history_screen.dart';
import 'package:workout_tracker/features/history/presentation/screens/history_session_detail_screen.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

WorkoutSet _set(String id, double kg, int reps) => WorkoutSet(
  id: id,
  weightKg: kg,
  reps: reps,
  easyReps: reps,
  mediumReps: 0,
  hardReps: 0,
);

/// A Tuesday "Chest + Shoulders" session [weeksAgo] weeks before Nov 10 2026,
/// with bench weight rising 2.5 kg per week.
WorkoutSession _tuesday(int weeksAgo, {bool withFly = true}) {
  final date = DateTime(2026, 11, 10 - 7 * weeksAgo);
  final bench = 60.0 + 2.5 * (4 - weeksAgo);
  return WorkoutSession(
    id: 'tue-$weeksAgo',
    date: date,
    weekday: DateTime.tuesday,
    workoutName: 'Chest + Shoulders',
    exerciseSets: {
      'Flat Bench Press': [
        _set('b1-$weeksAgo', bench, 8),
        _set('b2-$weeksAgo', bench, 7),
      ],
      if (withFly) 'Pec Deck Fly': [_set('f-$weeksAgo', 40, 12)],
    },
  );
}

WorkoutSession _thursday(int weeksAgo) {
  final date = DateTime(2026, 11, 12 - 7 * weeksAgo);
  return WorkoutSession(
    id: 'thu-$weeksAgo',
    date: date,
    weekday: DateTime.thursday,
    workoutName: 'Legs',
    exerciseSets: {
      'Barbell Back Squat': [_set('s-$weeksAgo', 70, 6)],
    },
  );
}

void main() {
  final repo = InMemoryWorkoutSessionRepository.instance;

  void clearAll() {
    repo.clear();
    InMemoryAchievementRepository.instance.clear();
    InMemoryBodyweightRepository.instance.clear();
    InMemoryLogRepository.instance.clear();
  }

  setUp(clearAll);
  tearDown(clearAll);

  group('SessionComparisonService.groupRoutines', () {
    test('groups by weekday + workout, oldest session first', () {
      final groups = SessionComparisonService.groupRoutines([
        _tuesday(0),
        _thursday(1),
        _tuesday(2),
        _tuesday(1),
      ]);

      expect(groups, hasLength(2));
      final tue = groups.firstWhere((g) => g.weekday == DateTime.tuesday);
      expect(tue.label, 'Tuesday · Chest + Shoulders');
      expect(tue.sessions.map((s) => s.id), ['tue-2', 'tue-1', 'tue-0']);
    });

    test('orders routines by most recent session', () {
      final groups = SessionComparisonService.groupRoutines([
        _tuesday(0), // Nov 10
        _thursday(2), // Oct 29
      ]);
      expect(groups.first.workoutName, 'Chest + Shoulders');
    });
  });

  group('SessionComparisonService.compare', () {
    WorkoutRoutineGroup tuesdayGroup(int count) =>
        SessionComparisonService.groupRoutines([
          for (var w = count - 1; w >= 0; w--) _tuesday(w),
        ]).single;

    test('takes the latest N sessions, oldest first', () {
      final comparison = SessionComparisonService.compare(
        group: tuesdayGroup(5),
        count: 3,
      );
      expect(comparison.sessions.map((s) => s.id), ['tue-2', 'tue-1', 'tue-0']);
    });

    test('clamps the count to the sessions available', () {
      final comparison = SessionComparisonService.compare(
        group: tuesdayGroup(2),
        count: 6,
      );
      expect(comparison.sessions, hasLength(2));
    });

    test('upTo compares a past session with the ones before it', () {
      final comparison = SessionComparisonService.compare(
        group: tuesdayGroup(5),
        count: 2,
        upTo: DateTime(2026, 10, 27),
      );
      expect(comparison.sessions.map((s) => s.id), ['tue-3', 'tue-2']);
    });

    test('computes best set, volume and change per exercise', () {
      final comparison = SessionComparisonService.compare(
        group: tuesdayGroup(3),
        count: 3,
      );

      final bench = comparison.exercises.firstWhere(
        (e) => e.exerciseName == 'Flat Bench Press',
      );
      // Bench: 65, 67.5, 70 kg for 8 + 7 reps.
      final stats = bench.perSession.map((s) => s!).toList();
      expect(stats.map((s) => s.bestSet.weightKg), [65, 67.5, 70]);
      expect(stats.map((s) => s.bestSet.reps), [8, 8, 8]);
      expect(stats.first.volume, 65 * 15);
      expect(stats.first.setCount, 2);

      expect(bench.changeFromPrevious(0), isNull);
      expect(bench.changeFromPrevious(1), closeTo(3.85, 0.01));
      expect(bench.changePercent, closeTo(7.69, 0.01));

      final fly = comparison.exercises.firstWhere(
        (e) => e.exerciseName == 'Pec Deck Fly',
      );
      expect(fly.changePercent, 0);
    });

    test('marks exercises skipped in a session and compares around gaps', () {
      final group = SessionComparisonService.groupRoutines([
        _tuesday(2),
        _tuesday(1, withFly: false),
        _tuesday(0),
      ]).single;

      final fly = SessionComparisonService.compare(
        group: group,
        count: 3,
      ).exercises.firstWhere((e) => e.exerciseName == 'Pec Deck Fly');

      expect(fly.perSession[1], isNull);
      expect(fly.changeFromPrevious(1), isNull);
      // Session 3 is compared with session 1, skipping the gap.
      expect(fly.changeFromPrevious(2), 0);
    });

    test('bodyweight exercises compare total reps instead of volume', () {
      final group = SessionComparisonService.groupRoutines([
        for (final (id, day, reps) in [('a', 2, 8), ('b', 9, 10)])
          WorkoutSession(
            id: id,
            date: DateTime(2026, 11, day),
            weekday: DateTime.monday,
            workoutName: 'Back + Forearms',
            exerciseSets: {
              'Pull-Ups': [_set('$id-1', 0, reps), _set('$id-2', 0, reps)],
            },
          ),
      ]).single;

      final pullUps = SessionComparisonService.compare(
        group: group,
        count: 2,
      ).exercises.single;
      expect(pullUps.isBodyweight, isTrue);
      expect(pullUps.perSession.map((s) => s!.totalReps), [16, 20]);
      expect(pullUps.changePercent, closeTo(25, 0.01));
    });

    test('total volume change across sessions', () {
      final comparison = SessionComparisonService.compare(
        group: tuesdayGroup(2),
        count: 2,
      );
      // 67.5×15 + 480 = 1492.5  →  70×15 + 480 = 1530
      expect(comparison.sessionVolumes, [1492.5, 1530]);
      expect(comparison.volumeChangePercent, closeTo(2.51, 0.01));
    });
  });

  group('CompareSessionsScreen', () {
    Widget app(Widget home) =>
        MaterialApp(theme: AppTheme.currentTheme, home: home);

    testWidgets('shows an empty state without repeated workouts', (
      tester,
    ) async {
      repo.saveSession(_tuesday(0));
      await tester.pumpWidget(app(const CompareSessionsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Not enough workouts yet'), findsOneWidget);
    });

    testWidgets('lets the user choose how many sessions to compare', (
      tester,
    ) async {
      for (var w = 7; w >= 0; w--) {
        repo.saveSession(_tuesday(w));
      }
      await tester.pumpWidget(app(const CompareSessionsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('8 available'), findsOneWidget);
      for (final label in ['2', '3', '4', '5', '6', 'All (8)']) {
        expect(find.text(label), findsWidgets, reason: label);
      }

      // Default is 3 sessions: the 3 most recent Tuesdays.
      expect(find.text('Nov 10'), findsWidgets);
      expect(find.text('Oct 27'), findsWidgets);
      expect(find.text('Oct 20'), findsNothing);

      await tester.tap(find.text('5'));
      await tester.pumpAndSettle();
      expect(find.text('Oct 13'), findsWidgets);
      expect(find.text('Oct 6'), findsNothing);

      await tester.tap(find.text('All (8)'));
      await tester.pumpAndSettle();
      expect(find.text('Sep 22'), findsWidgets);

      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(find.text('Nov 3'), findsWidgets);
      expect(find.text('Oct 27'), findsNothing);
    });

    testWidgets('switching workout updates the comparison', (tester) async {
      for (var w = 2; w >= 0; w--) {
        repo.saveSession(_tuesday(w));
        repo.saveSession(_thursday(w));
      }
      await tester.pumpWidget(app(const CompareSessionsScreen()));
      await tester.pumpAndSettle();

      // Most recently trained routine (Thursday Legs) is preselected.
      expect(find.text('Barbell Back Squat'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('compare-workout-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tuesday · Chest + Shoulders  (3)').last);
      await tester.pumpAndSettle();

      expect(find.text('Flat Bench Press'), findsOneWidget);
      expect(find.text('Barbell Back Squat'), findsNothing);
    });

    testWidgets('History opens Compare from the button', (tester) async {
      repo.saveSession(_tuesday(1));
      repo.saveSession(_tuesday(0));
      await tester.pumpWidget(app(const HistoryScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Compare sessions'));
      await tester.pumpAndSettle();
      expect(find.byType(CompareSessionsScreen), findsOneWidget);
      expect(find.text('Compare Sessions'), findsOneWidget);
    });

    testWidgets('History hides Compare when nothing repeats', (tester) async {
      repo.saveSession(_tuesday(0));
      repo.saveSession(_thursday(0));
      await tester.pumpWidget(app(const HistoryScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Compare sessions'), findsNothing);
    });

    testWidgets('session detail compares with earlier sessions only', (
      tester,
    ) async {
      for (var w = 3; w >= 0; w--) {
        repo.saveSession(_tuesday(w));
      }
      final past = repo.getSessionById('tue-1')!;
      await tester.pumpWidget(app(HistorySessionDetailScreen(session: past)));
      await tester.pumpAndSettle();

      final button = find.text('Compare with previous sessions');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('3 available'), findsOneWidget);
      expect(find.text('Nov 3'), findsWidgets);
      expect(find.text('Nov 10'), findsNothing);
    });

    testWidgets('oldest session has no compare button', (tester) async {
      repo.saveSession(_tuesday(1));
      repo.saveSession(_tuesday(0));
      await tester.pumpWidget(
        app(HistorySessionDetailScreen(session: repo.getSessionById('tue-1')!)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Compare with previous sessions'), findsNothing);
    });
  });
}
