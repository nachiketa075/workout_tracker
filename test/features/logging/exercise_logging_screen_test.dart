import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/presentation/screens/exercise_logging_screen.dart';
import 'package:workout_tracker/features/today/presentation/screens/today_screen.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';

Widget createLoggingSubject(Exercise exercise) {
  return MaterialApp(
    theme: AppTheme.currentTheme,
    home: ExerciseLoggingScreen(exercise: exercise),
  );
}

void main() {
  setUp(() {
    InMemoryLogRepository.instance.clear();
  });

  group('ExerciseLoggingScreen Tests', () {
    const testExercise = Exercise(
      name: 'Flat Bench Press',
      targetMuscle: 'Chest',
      isOptional: false,
    );

    testWidgets('displays exercise name and target muscle', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      expect(find.text('Flat Bench Press'), findsWidgets);
      expect(find.text('Chest'), findsOneWidget);
      expect(find.text('No sets logged yet'), findsOneWidget);
    });

    testWidgets(
        'exercise weight field is clearly visible with Weight (kg), Total Reps, and Rep Effort',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      expect(find.text('Weight (kg)'), findsOneWidget);
      expect(find.text('Total Reps'), findsOneWidget);
      expect(find.text('Rep Effort'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Hard'), findsOneWidget);
      expect(find.text('kg'), findsOneWidget);
    });

    testWidgets(
        'exercise weight accepts decimal kg such as 5, 10, 12.5, 25 kg', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      final testWeights = ['5', '10', '12.5', '25'];
      final expectedValues = [5.0, 10.0, 12.5, 25.0];

      for (var i = 0; i < testWeights.length; i++) {
        await tester.enterText(
          find.byKey(const ValueKey('weight_input')),
          testWeights[i],
        );
        await tester.enterText(
          find.byKey(const ValueKey('total_reps_input')),
          '10',
        );
        await tester.enterText(
          find.byKey(const ValueKey('easy_reps_input')),
          '5',
        );
        await tester.enterText(
          find.byKey(const ValueKey('medium_reps_input')),
          '3',
        );
        await tester.enterText(
          find.byKey(const ValueKey('hard_reps_input')),
          '2',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Add Set'));
        await tester.tap(find.widgetWithText(ElevatedButton, 'Add Set'));
        await tester.pumpAndSettle();

        final sets =
            InMemoryLogRepository.instance.getSetsForExercise(testExercise.name);
        expect(sets.length, i + 1);
        expect(sets.last.weightKg, expectedValues[i]);
        expect(find.text('${testWeights[i]} kg'), findsOneWidget);
      }
    });

    testWidgets(
        'valid rep effort breakdown (8 + 7 + 5 = 20) saves and renders cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('weight_input')), '25');
      await tester.enterText(
        find.byKey(const ValueKey('total_reps_input')),
        '20',
      );
      await tester.enterText(
        find.byKey(const ValueKey('easy_reps_input')),
        '8',
      );
      await tester.enterText(
        find.byKey(const ValueKey('medium_reps_input')),
        '7',
      );
      await tester.enterText(
        find.byKey(const ValueKey('hard_reps_input')),
        '5',
      );
      await tester.pumpAndSettle();

      expect(find.text('Total: 20 / 20 reps ✓'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.pumpAndSettle();

      final sets =
          InMemoryLogRepository.instance.getSetsForExercise(testExercise.name);
      expect(sets.length, 1);
      expect(sets.first.weightKg, 25.0);
      expect(sets.first.reps, 20);
      expect(sets.first.easyReps, 8);
      expect(sets.first.mediumReps, 7);
      expect(sets.first.hardReps, 5);

      expect(find.text('SET 1'), findsOneWidget);
      expect(find.text('25 kg'), findsOneWidget);
      expect(find.text('20 reps'), findsOneWidget);
      expect(find.text('Easy 8'), findsOneWidget);
      expect(find.text('Medium 7'), findsOneWidget);
      expect(find.text('Hard 5'), findsOneWidget);
    });

    testWidgets('valid rep breakdown allowing zeros (20 + 0 + 0 = 20) saves', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('weight_input')), '40');
      await tester.enterText(
        find.byKey(const ValueKey('total_reps_input')),
        '20',
      );
      await tester.enterText(
        find.byKey(const ValueKey('easy_reps_input')),
        '20',
      );
      await tester.enterText(
        find.byKey(const ValueKey('medium_reps_input')),
        '0',
      );
      await tester.enterText(
        find.byKey(const ValueKey('hard_reps_input')),
        '0',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.pumpAndSettle();

      final sets =
          InMemoryLogRepository.instance.getSetsForExercise(testExercise.name);
      expect(sets.length, 1);
      expect(sets.first.easyReps, 20);
      expect(sets.first.mediumReps, 0);
      expect(sets.first.hardReps, 0);
    });

    testWidgets(
        'invalid rep breakdown (10 + 8 + 5 != 20) shows validation error and prevents save',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('weight_input')), '25');
      await tester.enterText(
        find.byKey(const ValueKey('total_reps_input')),
        '20',
      );
      await tester.enterText(
        find.byKey(const ValueKey('easy_reps_input')),
        '10',
      );
      await tester.enterText(
        find.byKey(const ValueKey('medium_reps_input')),
        '8',
      );
      await tester.enterText(
        find.byKey(const ValueKey('hard_reps_input')),
        '5',
      );
      await tester.pumpAndSettle();

      expect(find.text('Total: 23 / 20 reps'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.pumpAndSettle();

      // Must show error and keep repository empty
      expect(
        find.text('Easy (10) + Medium (8) + Hard (5) = 23 must equal Total (20).'),
        findsOneWidget,
      );
      expect(
        InMemoryLogRepository.instance.getSetsForExercise(testExercise.name),
        isEmpty,
      );
    });

    testWidgets(
        'exercise weight handles comma separator seamlessly from Android numeric keyboards',
        (WidgetTester tester) async {
      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('weight_input')), '12,5');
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

      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Set'));
      await tester.pumpAndSettle();

      final sets =
          InMemoryLogRepository.instance.getSetsForExercise(testExercise.name);
      expect(sets.length, 1);
      expect(sets.first.weightKg, 12.5);
      expect(find.text('12.5 kg'), findsOneWidget);
    });

    testWidgets('allows editing an existing set breakdown and weight', (
      WidgetTester tester,
    ) async {
      InMemoryLogRepository.instance.addSet(
        testExercise.name,
        const WorkoutSet(
          id: 'set-1',
          weightKg: 60.0,
          reps: 10,
          easyReps: 4,
          mediumReps: 4,
          hardReps: 2,
        ),
      );

      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      expect(find.text('60 kg'), findsOneWidget);
      expect(find.text('10 reps'), findsOneWidget);

      await tester.ensureVisible(find.byTooltip('Edit Set'));
      await tester.tap(find.byTooltip('Edit Set'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Set 1'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('edit_weight_input')),
        '65',
      );
      await tester.enterText(
        find.byKey(const ValueKey('edit_total_reps_input')),
        '12',
      );
      await tester.enterText(
        find.byKey(const ValueKey('edit_easy_reps_input')),
        '5',
      );
      await tester.enterText(
        find.byKey(const ValueKey('edit_medium_reps_input')),
        '4',
      );
      await tester.enterText(
        find.byKey(const ValueKey('edit_hard_reps_input')),
        '3',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('65 kg'), findsOneWidget);
      expect(find.text('12 reps'), findsOneWidget);
      expect(find.text('Easy 5'), findsOneWidget);
      expect(find.text('Medium 4'), findsOneWidget);
      expect(find.text('Hard 3'), findsOneWidget);
    });

    testWidgets('allows deleting an existing set', (WidgetTester tester) async {
      InMemoryLogRepository.instance.addSet(
        testExercise.name,
        const WorkoutSet(
          id: 'set-to-delete',
          weightKg: 70.0,
          reps: 8,
          easyReps: 0,
          mediumReps: 2,
          hardReps: 6,
        ),
      );

      await tester.pumpWidget(createLoggingSubject(testExercise));
      await tester.pumpAndSettle();

      expect(find.text('SET 1'), findsOneWidget);

      await tester.ensureVisible(find.byTooltip('Delete Set'));
      await tester.tap(find.byTooltip('Delete Set'));
      await tester.pumpAndSettle();

      expect(find.text('SET 1'), findsNothing);
      expect(find.text('No sets logged yet'), findsOneWidget);
    });

    testWidgets(
        'tapping an exercise card on TodayScreen opens ExerciseLoggingScreen',
        (WidgetTester tester) async {
      final monday = DateTime(2026, 11, 9);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: TodayScreen(selectedDate: monday),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Deadlift'));
      await tester.pumpAndSettle();

      expect(find.text('Deadlift'), findsWidgets);
      expect(find.text('Back / Posterior Chain'), findsOneWidget);
      expect(find.text('ADD SET'), findsOneWidget);
    });
  });
}
