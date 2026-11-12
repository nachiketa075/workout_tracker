import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/models/achievement.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/presentation/screens/exercise_logging_screen.dart';
import 'package:workout_tracker/features/progress/domain/services/exercise_progress_calculator.dart';
import 'package:workout_tracker/features/progress/presentation/widgets/exercise_progress_chart.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

WorkoutSet _makeSet(String id, double weightKg, int reps) {
  return WorkoutSet(
    id: id,
    weightKg: weightKg,
    reps: reps,
    easyReps: reps,
    mediumReps: 0,
    hardReps: 0,
  );
}

WorkoutSession _makeSquatSession({
  required String id,
  required DateTime date,
  required List<WorkoutSet> sets,
  String exerciseName = 'Barbell Back Squat',
}) {
  return WorkoutSession(
    id: id,
    date: date,
    weekday: date.weekday,
    workoutName: 'Leg Day',
    exerciseSets: {
      exerciseName: sets,
    },
  );
}

void main() {
  final sessionRepo = InMemoryWorkoutSessionRepository.instance;
  final achievementRepo = InMemoryAchievementRepository.instance;
  final logRepo = InMemoryLogRepository.instance;
  const calculator = ExerciseProgressCalculator.instance;

  setUp(() {
    sessionRepo.clear();
    achievementRepo.clear();
    logRepo.clear();
    ThemeNotifier.instance.reset();
  });

  tearDown(() {
    ThemeNotifier.instance.reset();
  });

  group('ExerciseProgressCalculator Unit Tests', () {
    test('1 & 2. Selects latest 4 completed sessions and orders chronologically', () {
      // Save 6 sessions intentionally out of chronological order
      final sessions = [
        _makeSquatSession(
          id: 's5',
          date: DateTime(2026, 11, 3),
          sets: [_makeSet('1', 60, 8)],
        ),
        _makeSquatSession(
          id: 's2',
          date: DateTime(2026, 10, 13),
          sets: [_makeSet('2', 45, 8)],
        ),
        _makeSquatSession(
          id: 's6',
          date: DateTime(2026, 11, 10),
          sets: [_makeSet('3', 65, 8)],
        ),
        _makeSquatSession(
          id: 's1',
          date: DateTime(2026, 10, 6),
          sets: [_makeSet('4', 40, 8)],
        ),
        _makeSquatSession(
          id: 's4',
          date: DateTime(2026, 10, 27),
          sets: [_makeSet('5', 55, 8)],
        ),
        _makeSquatSession(
          id: 's3',
          date: DateTime(2026, 10, 20),
          sets: [_makeSet('6', 50, 8)],
        ),
        // Unrelated session for another exercise must be excluded
        _makeSquatSession(
          id: 'other',
          date: DateTime(2026, 11, 11),
          exerciseName: 'Bench Press',
          sets: [_makeSet('7', 90, 5)],
        ),
      ];

      final result = calculator.calculateFromSessions(
        exerciseName: 'Barbell Back Squat',
        allSessions: sessions,
      );

      expect(result.sessions.length, 4);
      expect(result.sessions.map((s) => s.sessionId).toList(), [
        's3', // Oct 20
        's4', // Oct 27
        's5', // Nov 3
        's6', // Nov 10
      ]);
      expect(
        result.sessions.map((s) => s.shortDateLabel).toList(),
        ['Oct 20', 'Oct 27', 'Nov 3', 'Nov 10'],
      );
    });

    test('3 & 4. Generates set-by-set series preserving set numbers and leaving missing sets null (never 0)', () {
      final s1 = _makeSquatSession(
        id: 's1',
        date: DateTime(2026, 10, 20),
        sets: [
          _makeSet('a1', 50, 8),
          _makeSet('a2', 50, 8),
        ], // 2 sets (Set 3 absent)
      );
      final s2 = _makeSquatSession(
        id: 's2',
        date: DateTime(2026, 10, 27),
        sets: [
          _makeSet('b1', 55, 8),
          _makeSet('b2', 52.5, 8),
          _makeSet('b3', 45, 10),
        ], // 3 sets
      );
      final s3 = _makeSquatSession(
        id: 's3',
        date: DateTime(2026, 11, 10),
        sets: [
          _makeSet('c1', 60, 8),
          _makeSet('c2', 60, 8),
        ], // 2 sets (Set 3 absent again)
      );

      final result = calculator.calculateFromSessions(
        exerciseName: 'Barbell Back Squat',
        allSessions: [s1, s2, s3],
      );

      expect(result.series.length, 3);

      // Set 1
      expect(result.series[0].label, 'Set 1');
      expect(
        result.series[0].pointsBySession.map((p) => p?.weightKg).toList(),
        [50.0, 55.0, 60.0],
      );

      // Set 2
      expect(result.series[1].label, 'Set 2');
      expect(
        result.series[1].pointsBySession.map((p) => p?.weightKg).toList(),
        [50.0, 52.5, 60.0],
      );

      // Set 3: null where absent, real 45 kg where present — NO fake 0 values!
      expect(result.series[2].label, 'Set 3');
      expect(result.series[2].pointsBySession[0], isNull);
      expect(result.series[2].pointsBySession[1]?.weightKg, 45.0);
      expect(result.series[2].pointsBySession[2], isNull);
    });

    test('5. Handles fewer than 4 sessions accurately without fabricating sessions', () {
      // 0 sessions
      final empty = calculator.calculateFromSessions(
        exerciseName: 'Barbell Back Squat',
        allSessions: const [],
      );
      expect(empty.isEmpty, isTrue);
      expect(empty.sessions, isEmpty);
      expect(empty.series, isEmpty);
      expect(empty.hasEnoughHistoryForTrends, isFalse);

      // 1 session
      final single = calculator.calculateFromSessions(
        exerciseName: 'Barbell Back Squat',
        allSessions: [
          _makeSquatSession(
            id: 's1',
            date: DateTime(2026, 11, 10),
            sets: [_makeSet('1', 60, 8)],
          ),
        ],
      );
      expect(single.sessions.length, 1);
      expect(single.hasEnoughHistoryForTrends, isFalse);
      expect(single.summary.strengthChangePercent, isNull);
      expect(single.summary.bestWeightKg, 60.0);
      expect(single.summary.bestSet?.reps, 8);
    });

    test('6, 7, 8 & 9. Calculates Strength (1RM), Volume, Weight, Rep percentages, Best Weight & Best Set accurately', () {
      // Oldest session:
      // Set 1: 50 kg x 8 (e1RM = 50 * (1 + 8/30) = 63.3333..., vol = 400)
      // Set 2: 50 kg x 8 (e1RM = 63.3333..., vol = 400)
      // Max weight = 50, totalVolume = 800, totalReps = 16, max e1RM = 63.3333...
      final oldest = _makeSquatSession(
        id: 'old',
        date: DateTime(2026, 10, 20),
        sets: [
          _makeSet('1', 50, 8),
          _makeSet('2', 50, 8),
        ],
      );

      // Middle session (ignored for oldest vs latest %, but included in chart)
      final middle = _makeSquatSession(
        id: 'mid',
        date: DateTime(2026, 10, 27),
        sets: [
          _makeSet('3', 55, 8),
          _makeSet('4', 55, 8),
        ],
      );

      // Latest session:
      // Set 1: 60 kg x 10 (e1RM = 60 * (1 + 10/30) = 80.0, vol = 600)
      // Set 2: 60 kg x 10 (e1RM = 80.0, vol = 600)
      // Max weight = 60 (+20%), totalVolume = 1200 (+50%), totalReps = 20 (+25%),
      // max e1RM = 80.0 vs 63.3333... => (80 - 63.3333) / 63.3333 = +26.3157%
      final latest = _makeSquatSession(
        id: 'new',
        date: DateTime(2026, 11, 10),
        sets: [
          _makeSet('5', 60, 10),
          _makeSet('6', 60, 10),
        ],
      );

      final result = calculator.calculateFromSessions(
        exerciseName: 'Barbell Back Squat',
        allSessions: [oldest, middle, latest],
      );

      expect(result.summary.strengthChangePercent, closeTo(26.315, 0.05));
      expect(result.summary.volumeChangePercent, closeTo(50.0, 0.01));
      expect(result.summary.weightChangePercent, closeTo(20.0, 0.01));
      expect(result.summary.repChangePercent, closeTo(25.0, 0.01));
      expect(result.summary.bestWeightKg, 60.0);
      expect(result.summary.bestSet?.weightKg, 60.0);
      expect(result.summary.bestSet?.reps, 10);

      // Also verify rep-driven strength gain when weight stays constant:
      final sameWeightMoreReps = calculator.calculateFromSessions(
        exerciseName: 'Barbell Back Squat',
        allSessions: [
          _makeSquatSession(
            id: 'a',
            date: DateTime(2026, 11, 1),
            sets: [_makeSet('1', 60, 5)], // e1RM = 70
          ),
          _makeSquatSession(
            id: 'b',
            date: DateTime(2026, 11, 8),
            sets: [_makeSet('2', 60, 10)], // e1RM = 80
          ),
        ],
      );
      expect(sameWeightMoreReps.summary.weightChangePercent, 0.0);
      expect(sameWeightMoreReps.summary.strengthChangePercent!, greaterThan(10.0));
    });

    test('10. Safely handles zero baseline data without division-by-zero or NaN/Infinity', () {
      final zeroWeightBaseline = _makeSquatSession(
        id: 'z1',
        date: DateTime(2026, 11, 1),
        exerciseName: 'Pull-Ups',
        sets: [_makeSet('1', 0, 10)],
      );
      final weightedLater = _makeSquatSession(
        id: 'z2',
        date: DateTime(2026, 11, 8),
        exerciseName: 'Pull-Ups',
        sets: [_makeSet('2', 10, 10)],
      );

      final result = calculator.calculateFromSessions(
        exerciseName: 'Pull-Ups',
        allSessions: [zeroWeightBaseline, weightedLater],
      );

      expect(result.summary.strengthChangePercent, isNull);
      expect(result.summary.volumeChangePercent, isNull);
      expect(result.summary.weightChangePercent, isNull);
      expect(result.summary.repChangePercent, 0.0);
      expect(
        ExerciseProgressCalculator.formatPercent(
          result.summary.strengthChangePercent,
        ),
        '--',
      );
    });
  });

  group('ExerciseLoggingScreen Progress Graph Widget Integration Tests', () {
    const squatExercise = Exercise(
      name: 'Barbell Back Squat',
      targetMuscle: 'Quads / Glutes',
      isOptional: false,
    );

    testWidgets('renders Not enough history yet when no completed sessions exist', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: const ExerciseLoggingScreen(exercise: squatExercise),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('EXERCISE PROGRESS'), findsOneWidget);
      expect(find.text('Not enough history yet'), findsOneWidget);
    });

    testWidgets(
        'renders chart, 4 session dates, metrics, interactive tooltip, preserves PR History & Set CRUD, and fits 320px phone',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Seed 4 completed sessions
      sessionRepo.saveSession(
        _makeSquatSession(
          id: 's1',
          date: DateTime(2026, 10, 20),
          sets: [
            _makeSet('1', 50, 8),
            _makeSet('2', 50, 8),
          ],
        ),
      );
      sessionRepo.saveSession(
        _makeSquatSession(
          id: 's2',
          date: DateTime(2026, 10, 27),
          sets: [
            _makeSet('3', 55, 8),
            _makeSet('4', 52.5, 8),
            _makeSet('5', 45, 10),
          ],
        ),
      );
      sessionRepo.saveSession(
        _makeSquatSession(
          id: 's3',
          date: DateTime(2026, 11, 3),
          sets: [
            _makeSet('6', 57.5, 8),
            _makeSet('7', 55, 8),
            _makeSet('8', 50, 10),
          ],
        ),
      );
      sessionRepo.saveSession(
        _makeSquatSession(
          id: 's4',
          date: DateTime(2026, 11, 10),
          sets: [
            _makeSet('9', 62.5, 8),
            _makeSet('10', 60, 8),
            _makeSet('11', 52.5, 10),
          ],
        ),
      );

      // Seed an existing PR so PR History navigation test passes (#11)
      achievementRepo.addAchievement(
        Achievement(
          id: 'pr-squat-1',
          exerciseId: 'barbell back squat',
          exerciseName: 'Barbell Back Squat',
          type: AchievementType.weightPR,
          weightKg: 62.5,
          reps: 8,
          volume: 500,
          date: DateTime(2026, 11, 10),
          previousBest: '57.5 kg × 8',
          sourceSessionId: 's4',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: const ExerciseLoggingScreen(exercise: squatExercise),
        ),
      );
      await tester.pumpAndSettle();

      // Must fit 320px narrow phone without overflow
      expect(tester.takeException(), isNull);

      // Verify progress header and 4 chronological dates
      expect(find.text('EXERCISE PROGRESS'), findsOneWidget);
      expect(find.text('Last 4 sessions'), findsOneWidget);
      expect(find.text('Oct 20'), findsOneWidget);
      expect(find.text('Oct 27'), findsOneWidget);
      expect(find.text('Nov 3'), findsOneWidget);
      expect(find.text('Nov 10'), findsOneWidget);

      // Verify Set legend labels
      expect(find.text('Set 1'), findsOneWidget);
      expect(find.text('Set 2'), findsOneWidget);
      expect(find.text('Set 3'), findsOneWidget);

      // Verify metrics below graph
      expect(find.textContaining('% Strength'), findsWidgets);
      expect(find.text('Volume Change'), findsOneWidget);
      expect(find.text('Weight Change'), findsOneWidget);
      expect(find.text('Rep Change'), findsOneWidget);
      expect(find.text('Best Weight'), findsOneWidget);
      expect(find.text('Best Set'), findsOneWidget);
      expect(find.text('62.5 kg'), findsOneWidget);
      expect(find.text('62.5 kg × 8'), findsOneWidget);

      // Scroll chart into view and tap Set 2 (60 kg x 8 reps) on Nov 10
      expect(find.byType(ExerciseProgressChart), findsOneWidget);
      final canvasFinder = find.byKey(
        const ValueKey('exercise_progress_chart_canvas'),
      );
      await tester.ensureVisible(canvasFinder);
      await tester.pumpAndSettle();

      final canvasRect = tester.getRect(canvasFinder);
      // Nov 10 is rightmost session dot; Set 2 (60 kg) sits at y ~= 72 inside canvas
      await tester.tapAt(Offset(canvasRect.right - 26, canvasRect.top + 72));
      await tester.pumpAndSettle();

      expect(find.text('60 kg × 8 reps'), findsOneWidget);

      // 12. Existing Add / Edit / Delete Set functionality still works
      await tester.ensureVisible(find.byKey(const ValueKey('weight_input')));
      await tester.enterText(find.byKey(const ValueKey('weight_input')), '65');
      await tester.enterText(
        find.byKey(const ValueKey('total_reps_input')),
        '8',
      );
      await tester.enterText(
        find.byKey(const ValueKey('easy_reps_input')),
        '4',
      );
      await tester.enterText(
        find.byKey(const ValueKey('medium_reps_input')),
        '4',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Add Set'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.pumpAndSettle();

      expect(find.text('SET 1'), findsOneWidget);
      expect(find.text('65 kg'), findsOneWidget);

      // 11. PR History chip still navigates cleanly
      await tester.ensureVisible(find.text('PR History'));
      await tester.tap(find.text('PR History'));
      await tester.pumpAndSettle();

      expect(find.text('PR HISTORY'), findsOneWidget);
      expect(find.text('NEW PR'), findsOneWidget);
      expect(find.text('62.5 kg × 8 reps'), findsOneWidget);
    });
  });
}
