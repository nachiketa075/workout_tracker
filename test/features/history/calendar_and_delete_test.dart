import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/models/achievement.dart';
import 'package:workout_tracker/features/history/presentation/screens/history_screen.dart';
import 'package:workout_tracker/features/history/presentation/screens/history_session_detail_screen.dart';
import 'package:workout_tracker/features/history/presentation/widgets/workout_calendar.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

WorkoutSession _session(String id, DateTime date, {String name = 'Legs'}) =>
    WorkoutSession(
      id: id,
      date: date,
      weekday: date.weekday,
      workoutName: name,
      exerciseSets: const {
        'Barbell Back Squat': [
          WorkoutSet(
            id: 'x',
            weightKg: 80,
            reps: 5,
            easyReps: 5,
            mediumReps: 0,
            hardReps: 0,
          ),
        ],
      },
    );

void main() {
  final sessions = InMemoryWorkoutSessionRepository.instance;
  final achievements = InMemoryAchievementRepository.instance;

  void clearAll() {
    sessions.clear();
    achievements.clear();
    InMemoryBodyweightRepository.instance.clear();
    InMemoryLogRepository.instance.clear();
  }

  setUp(clearAll);
  tearDown(clearAll);

  group('WorkoutCalendar', () {
    final today = DateTime(2026, 11, 15);
    WorkoutSession? opened;

    Future<void> pump(WidgetTester tester, List<WorkoutSession> list) async {
      opened = null;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: Scaffold(
            body: WorkoutCalendar(
              sessions: list,
              today: today,
              onOpenSession: (s) => opened = s,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the current month with its workout count',
        (tester) async {
      await pump(tester, [
        _session('a', DateTime(2026, 11, 3)),
        _session('b', DateTime(2026, 11, 12)),
        _session('c', DateTime(2026, 10, 30)),
      ]);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('2 workouts'), findsOneWidget);
      // November 2026 starts on a Sunday: 6 leading blanks, 30 days.
      expect(find.byKey(const ValueKey('calendar-day-30')), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-day-31')), findsNothing);
    });

    testWidgets('tapping a workout day opens it; other days do nothing',
        (tester) async {
      final target = _session('b', DateTime(2026, 11, 12));
      await pump(tester, [target]);

      await tester.tap(find.byKey(const ValueKey('calendar-day-11')));
      await tester.pumpAndSettle();
      expect(opened, isNull);

      await tester.tap(find.byKey(const ValueKey('calendar-day-12')));
      await tester.pumpAndSettle();
      expect(opened?.id, 'b');
    });

    testWidgets('navigates to earlier months but not into the future',
        (tester) async {
      await pump(tester, [_session('c', DateTime(2026, 10, 30))]);

      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('1 workout'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('calendar-day-30')));
      await tester.pumpAndSettle();
      expect(opened?.id, 'c');
    });
  });

  group('Delete workout', () {
    Future<void> openDetail(WidgetTester tester, WorkoutSession s) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.currentTheme, home: const HistoryScreen()),
      );
      await tester.pumpAndSettle();
      final card = find.text(s.workoutName);
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.byType(HistorySessionDetailScreen), findsOneWidget);
    }

    testWidgets('removes the session and its records after confirming',
        (tester) async {
      final keep = _session('keep', DateTime(2026, 11, 5), name: 'Arms');
      final remove = _session('remove', DateTime(2026, 11, 12));
      sessions
        ..saveSession(keep)
        ..saveSession(remove);
      achievements.addAchievement(
        Achievement(
          id: 'pr',
          exerciseId: 'barbell back squat',
          exerciseName: 'Barbell Back Squat',
          type: AchievementType.weightPR,
          weightKg: 80,
          reps: 5,
          volume: 400,
          date: remove.date,
          previousBest: '75 kg × 5',
          sourceSessionId: 'remove',
        ),
      );

      await openDetail(tester, remove);
      await tester.tap(find.byTooltip('Delete workout'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this workout?'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(sessions.getSessionById('remove'), isNull);
      expect(sessions.getSessionById('keep'), isNotNull);
      expect(achievements.getAllAchievements(), isEmpty);
      expect(find.byType(HistorySessionDetailScreen), findsNothing);
      expect(find.text('Deleted Legs workout.'), findsOneWidget);
    });

    testWidgets('cancel keeps the session', (tester) async {
      final s = _session('s', DateTime(2026, 11, 12));
      sessions.saveSession(s);

      await openDetail(tester, s);
      await tester.tap(find.byTooltip('Delete workout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(sessions.getSessionById('s'), isNotNull);
      expect(find.byType(HistorySessionDetailScreen), findsOneWidget);
    });
  });
}
