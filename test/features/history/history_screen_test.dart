import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/app.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/models/achievement.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/history/presentation/screens/history_screen.dart';
import 'package:workout_tracker/features/history/presentation/screens/history_session_detail_screen.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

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

  Widget subject() =>
      MaterialApp(theme: AppTheme.currentTheme, home: const HistoryScreen());

  WorkoutSession buildSession({
    required String id,
    required DateTime date,
    required String name,
  }) => WorkoutSession(
    id: id,
    date: date,
    weekday: date.weekday,
    workoutName: name,
    exerciseSets: const {
      'Flat Bench Press': [
        WorkoutSet(
          id: 'a',
          weightKg: 60,
          reps: 8,
          easyReps: 4,
          mediumReps: 3,
          hardReps: 1,
        ),
        WorkoutSet(
          id: 'b',
          weightKg: 62.5,
          reps: 6,
          easyReps: 2,
          mediumReps: 2,
          hardReps: 2,
        ),
      ],
      'Pec Deck Fly': [
        WorkoutSet(
          id: 'c',
          weightKg: 40,
          reps: 12,
          easyReps: 12,
          mediumReps: 0,
          hardReps: 0,
        ),
      ],
    },
  );

  group('HistoryFormats', () {
    test('formats volume compactly', () {
      expect(HistoryFormats.compactKg(3240), '3,240 kg');
      expect(HistoryFormats.compactKg(980), '980 kg');
      expect(HistoryFormats.compactKg(12500), '12.5k kg');
      expect(HistoryFormats.compactKg(250000), '250k kg');
    });

    test('formats dates', () {
      expect(
        HistoryFormats.longDate(DateTime(2026, 11, 12)),
        'Thursday, Nov 12 2026',
      );
      expect(
        HistoryFormats.shortDate(
          DateTime(2026, 11, 10),
          relativeTo: DateTime(2026, 11, 12),
        ),
        'Tue · Nov 10',
      );
      expect(
        HistoryFormats.shortDate(
          DateTime(2025, 12, 31),
          relativeTo: DateTime(2026, 11, 12),
        ),
        'Wed · Dec 31 2025',
      );
    });
  });

  group('HistoryScreen', () {
    testWidgets('shows an empty state when nothing is completed', (
      tester,
    ) async {
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      expect(find.text('No workouts yet'), findsOneWidget);
      expect(find.text('Completed Workouts'), findsNothing);
    });

    testWidgets('lists completed sessions newest first with summary totals', (
      tester,
    ) async {
      sessions.saveSession(
        buildSession(
          id: 'old',
          date: DateTime(2026, 11, 3),
          name: 'Chest + Shoulders',
        ),
      );
      sessions.saveSession(
        buildSession(
          id: 'new',
          date: DateTime(2026, 11, 10),
          name: 'Back + Forearms',
        ),
      );

      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      // Summary: 2 workouts, 6 sets, volume 2×(480+375+480)=2,670 kg.
      expect(find.text('Workouts'), findsOneWidget);
      // Scoped to the summary stats: the calendar also shows day numbers.
      Finder stat(String label, String value) => find.descendant(
            of: find.ancestor(
              of: find.text(label),
              matching: find.byType(Column),
            ).first,
            matching: find.text(value),
          );
      expect(stat('Workouts', '2'), findsOneWidget);
      expect(find.text('Sets'), findsOneWidget);
      expect(stat('Sets', '6'), findsOneWidget);
      expect(find.text('2,670 kg'), findsOneWidget);

      // Newest first.
      final newY = tester
          .getTopLeft(find.textContaining('Nov 10', findRichText: true))
          .dy;
      final oldY = tester
          .getTopLeft(find.textContaining('Nov 3', findRichText: true))
          .dy;
      expect(newY, lessThan(oldY));
      expect(find.text('2 exercises'), findsNWidgets(2));
      expect(find.text('3 sets'), findsNWidgets(2));
    });

    testWidgets('shows a PR chip when the session earned records', (
      tester,
    ) async {
      final session = buildSession(
        id: 'with-pr',
        date: DateTime(2026, 11, 10),
        name: 'Chest + Shoulders',
      );
      sessions.saveSession(session);
      achievements.addAchievement(
        Achievement(
          id: 'pr-1',
          exerciseId: 'flat bench press',
          exerciseName: 'Flat Bench Press',
          type: AchievementType.weightPR,
          weightKg: 62.5,
          reps: 6,
          volume: 375,
          date: session.date,
          previousBest: '60 kg × 8',
          sourceSessionId: session.id,
        ),
      );

      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      expect(find.text('1 PR'), findsOneWidget);
    });

    testWidgets('opens the session detail with sets and personal records', (
      tester,
    ) async {
      final session = buildSession(
        id: 'detail',
        date: DateTime(2026, 11, 10),
        name: 'Chest + Shoulders',
      );
      sessions.saveSession(session);
      achievements.addAchievement(
        Achievement(
          id: 'pr-1',
          exerciseId: 'flat bench press',
          exerciseName: 'Flat Bench Press',
          type: AchievementType.weightPR,
          weightKg: 62.5,
          reps: 6,
          volume: 375,
          date: session.date,
          previousBest: '60 kg × 8',
          sourceSessionId: session.id,
        ),
      );
      InMemoryBodyweightRepository.instance.setBodyweight(session.date, 71.5);

      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Chest + Shoulders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chest + Shoulders'));
      await tester.pumpAndSettle();

      expect(find.byType(HistorySessionDetailScreen), findsOneWidget);
      expect(find.text('TUESDAY, NOV 10 2026'), findsOneWidget);
      expect(find.text('Flat Bench Press'), findsWidgets);
      expect(find.text('Set 1'), findsWidgets);
      expect(find.text('60 kg × 8'), findsOneWidget);
      expect(find.text('62.5 kg × 6'), findsOneWidget);
      expect(find.text('Personal Records'), findsOneWidget);
      expect(find.text('Flat Bench Press · Weight PR'), findsOneWidget);
      expect(find.text('Bodyweight 71.5 kg'), findsOneWidget);
      expect(find.text('4 easy · 3 medium · 1 hard'), findsOneWidget);
    });
  });

  group('History tab integration', () {
    testWidgets('sample data appears in the History tab', (tester) async {
      DemoDataService.instance.loadSampleData(today: DateTime(2026, 11, 12));

      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.calendar_month_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Completed Workouts'), findsOneWidget);
      expect(find.text('${DemoDataService.defaultSessionCount}'), findsWidgets);
      expect(find.text('No workouts yet'), findsNothing);
    });
  });
}
