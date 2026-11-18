import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/logging/presentation/screens/exercise_logging_screen.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

void main() {
  final repo = InMemoryWorkoutSessionRepository.instance;
  final now = DateTime.now();
  DateTime daysAgo(int d) => DateTime(now.year, now.month, now.day - d);

  setUp(() {
    repo.clear();
    InMemoryLogRepository.instance.clear();
    RestTimer.instance.resetForTest();
  });
  tearDown(() {
    repo.clear();
    InMemoryLogRepository.instance.clear();
    RestTimer.instance.resetForTest();
  });

  WorkoutSession session(String id, DateTime date, List<WorkoutSet> sets,
          {String exercise = 'Deadlift'}) =>
      WorkoutSession(
        id: id,
        date: date,
        weekday: date.weekday,
        workoutName: 'Back + Forearms',
        exerciseSets: {exercise: sets},
      );

  const s1 = WorkoutSet(
    id: 'a',
    weightKg: 100,
    reps: 5,
    easyReps: 2,
    mediumReps: 2,
    hardReps: 1,
  );
  const s2 = WorkoutSet(
    id: 'b',
    weightKg: 102.5,
    reps: 3,
    easyReps: 0,
    mediumReps: 1,
    hardReps: 2,
  );

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.currentTheme,
        home: const ExerciseLoggingScreen(
          exercise: Exercise(name: 'Deadlift', targetMuscle: 'Back'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester, Finder f) =>
      tester.widget<TextField>(f).controller!.text;

  testWidgets('shows the most recent earlier session only', (tester) async {
    repo.saveSession(session('old', daysAgo(14), [_w(80, 5)]));
    repo.saveSession(session('last', daysAgo(7), [s1, s2]));
    repo.saveSession(session('other', daysAgo(1), [_w(60, 10)],
        exercise: 'Lat Pulldown'));
    await open(tester);

    expect(find.textContaining('LAST TIME'), findsOneWidget);
    expect(find.text('S1  100×5'), findsOneWidget);
    expect(find.text('S2  102.5×3'), findsOneWidget);
    expect(find.text('S1  80×5'), findsNothing);
    expect(find.text('S1  60×10'), findsNothing);
  });

  testWidgets('hidden when the exercise has no earlier session',
      (tester) async {
    repo.saveSession(session('today', daysAgo(0), [s1]));
    await open(tester);
    expect(find.textContaining('LAST TIME'), findsNothing);
  });

  testWidgets('tapping a set fills weight, reps and effort', (tester) async {
    repo.saveSession(session('last', daysAgo(7), [s1, s2]));
    await open(tester);

    await tester.tap(find.text('S2  102.5×3'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    expect(fieldText(tester, fields.at(0)), '102.5');
    expect(fieldText(tester, fields.at(1)), '3');
    expect(fieldText(tester, find.byKey(const ValueKey('easy_reps_input'))),
        '0');
    expect(
        fieldText(tester, find.byKey(const ValueKey('medium_reps_input'))),
        '1');
    expect(fieldText(tester, find.byKey(const ValueKey('hard_reps_input'))),
        '2');

    // The filled set is valid and can be added straight away.
    await tester.ensureVisible(find.text('Add Set'));
    await tester.tap(find.text('Add Set'));
    await tester.pump();
    final logged = InMemoryLogRepository.instance.getSetsForExercise('Deadlift');
    expect(logged.single.weightKg, 102.5);
    expect(logged.single.hardReps, 2);
    RestTimer.instance.reset();
    await tester.pump();
  });
}

WorkoutSet _w(double kg, int reps) => WorkoutSet(
      id: '$kg-$reps',
      weightKg: kg,
      reps: reps,
      easyReps: reps,
      mediumReps: 0,
      hardReps: 0,
    );
