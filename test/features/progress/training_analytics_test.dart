import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/progress/domain/services/training_analytics.dart';
import 'package:workout_tracker/features/progress/presentation/screens/progress_screen.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

WorkoutSession _session(DateTime date, Map<String, List<(double, int)>> sets) =>
    WorkoutSession(
      id: 's-${date.toIso8601String()}',
      date: date,
      weekday: date.weekday,
      workoutName: 'Test',
      exerciseSets: {
        for (final e in sets.entries)
          e.key: [
            for (final (kg, reps) in e.value)
              WorkoutSet(
                id: '${e.key}-$kg-$reps',
                weightKg: kg,
                reps: reps,
                easyReps: reps,
                mediumReps: 0,
                hardReps: 0,
              ),
          ],
      },
    );

void main() {
  // Sunday Nov 15 2026; its week starts Monday Nov 9.
  final today = DateTime(2026, 11, 15);
  DateTime d(int month, int day) => DateTime(2026, month, day);

  group('TrainingAnalytics', () {
    test('empty history', () {
      final a = TrainingAnalytics.from(const [], today: today);
      expect(a.isEmpty, isTrue);
      expect(a.weeks, hasLength(8));
      expect(a.currentStreak, 0);
      expect(a.topGains, isEmpty);
    });

    test('weekly volume buckets Monday to Sunday', () {
      final a = TrainingAnalytics.from([
        _session(d(11, 9), {'Squat': [(100, 5)]}), // Mon, this week
        _session(d(11, 15), {'Squat': [(100, 5)]}), // Sun, this week
        _session(d(11, 8), {'Squat': [(100, 10)]}), // Sun, last week
      ], today: today);

      expect(a.weeks.last.weekStart, d(11, 9));
      expect(a.weeks.last.volume, 1000);
      expect(a.weeks.last.workouts, 2);
      expect(a.weeks[a.weeks.length - 2].volume, 1000);
      expect(a.weeks[a.weeks.length - 2].workouts, 1);
      expect(a.weeks.first.weekStart, d(9, 21));
      expect(a.workoutsThisWeek, 2);
    });

    test('streaks count consecutive training days', () {
      final a = TrainingAnalytics.from([
        for (final day in [1, 2, 3, 4]) _session(d(11, day), {}), // 4 in a row
        for (final day in [12, 13, 14]) _session(d(11, day), {}), // up to yesterday
      ], today: today);

      expect(a.currentStreak, 3, reason: 'today not trained yet');
      expect(a.longestStreak, 4);

      final withToday = TrainingAnalytics.from([
        _session(d(11, 14), {}),
        _session(d(11, 15), {}),
      ], today: today);
      expect(withToday.currentStreak, 2);

      final broken = TrainingAnalytics.from([_session(d(11, 12), {})],
          today: today);
      expect(broken.currentStreak, 0);
    });

    test('scheduled rest days without a session do not break streaks', () {
      // Sunday rest days; Monday Nov 16 2026, nothing logged yet today.
      final monday = DateTime(2026, 11, 16);
      final sessions = [
        for (final day in [2, 3, 4, 5, 6, 7]) _session(d(11, day), {}),
        for (final day in [9, 10, 11, 12, 13, 14]) _session(d(11, day), {}),
      ];

      final restAware = TrainingAnalytics.from(
        sessions,
        today: monday,
        restWeekdays: {DateTime.sunday},
      );
      expect(restAware.currentStreak, 12, reason: 'Sundays are skipped');
      expect(restAware.longestStreak, 12);

      final calendar = TrainingAnalytics.from(sessions, today: monday);
      expect(calendar.currentStreak, 0, reason: 'unchanged without rest days');
      expect(calendar.longestStreak, 6);

      // A missed training day (Friday Nov 13) still ends the streak.
      final missed = TrainingAnalytics.from(
        [
          for (final day in [9, 10, 11, 12, 14]) _session(d(11, day), {}),
        ],
        today: monday,
        restWeekdays: {DateTime.sunday},
      );
      expect(missed.currentStreak, 1);
      expect(missed.longestStreak, 4);
    });

    test('last 30 days totals include today and exclude older', () {
      final a = TrainingAnalytics.from([
        _session(d(10, 17), {'Squat': [(100, 5)]}), // day 30 back: included
        _session(d(10, 16), {'Squat': [(100, 5)]}), // 31 back: excluded
        _session(d(11, 15), {'Squat': [(50, 10)]}),
      ], today: today);
      expect(a.workoutsLast30Days, 2);
      expect(a.volumeLast30Days, 1000);
    });

    test('top gains rank exercises by estimated 1RM increase', () {
      final a = TrainingAnalytics.from([
        _session(d(10, 20), {
          'Squat': [(100, 5)],
          'Curl': [(20, 10)],
          'Row': [(60, 10)],
          'Pull-Ups': [(0, 8)],
        }),
        _session(d(11, 10), {
          'Squat': [(110, 5)], // +10%
          'Curl': [(25, 10)], // +25%
          'Row': [(55, 10)], // decrease: not listed
          'Pull-Ups': [(0, 12)], // bodyweight: no 1RM
        }),
        _session(d(11, 12), {'Bench': [(80, 5)]}), // single session
      ], today: today);

      expect(a.topGains.map((g) => g.exerciseName), ['Curl', 'Squat']);
      expect(a.topGains.first.changePercent, closeTo(25, 0.01));
      expect(a.topGains.first.sessions, 2);
    });
  });

  group('Progress screen analytics', () {
    void clearAll() {
      InMemoryWorkoutSessionRepository.instance.clear();
      InMemoryAchievementRepository.instance.clear();
      InMemoryBodyweightRepository.instance.clear();
      InMemoryLogRepository.instance.clear();
    }

    setUp(clearAll);
    tearDown(clearAll);

    Future<void> pumpProgress(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.currentTheme, home: const ProgressScreen()),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('placeholder without workouts', (tester) async {
      await pumpProgress(tester, const Size(400, 850));
      expect(find.text('Progress analytics will appear here.'), findsOneWidget);
      expect(find.text('Weekly volume'), findsNothing);
    });

    testWidgets('shows streak, weekly volume and gains with sample data',
        (tester) async {
      DemoDataService.instance.loadSampleData();
      await pumpProgress(tester, const Size(400, 850));

      expect(find.text('Analytics preview'), findsNothing);
      expect(find.text('Day streak'), findsOneWidget);
      // Sample data covers every training day up to yesterday; the weekly
      // rest day does not break the streak.
      expect(find.text('${DemoDataService.defaultSessionCount}'), findsWidgets);
      expect(find.text('Weekly volume'), findsOneWidget);
      expect(find.text('This wk'), findsOneWidget);
      expect(find.text('Top strength gains'), findsOneWidget);
      expect(find.textContaining('Est. 1RM'), findsWidgets);
    });

    testWidgets('fits a 320px phone without overflow', (tester) async {
      DemoDataService.instance.loadSampleData();
      await pumpProgress(tester, const Size(320, 640));
      expect(tester.takeException(), isNull);
    });
  });
}
