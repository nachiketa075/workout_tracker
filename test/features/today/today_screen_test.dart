import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/today/presentation/screens/today_screen.dart';
import 'package:workout_tracker/features/today/presentation/widgets/exercise_card.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

Widget createTestSubject({DateTime? selectedDate}) {
  return MaterialApp(
    theme: AppTheme.currentTheme,
    home: TodayScreen(selectedDate: selectedDate),
  );
}

void main() {
  setUp(() {
    InMemoryBodyweightRepository.instance.clear();
    InMemoryWorkoutSessionRepository.instance.clear();
    InMemoryAchievementRepository.instance.clear();
    InMemoryLogRepository.instance.clear();
  });

  group('TodayScreen Widget Tests', () {
    testWidgets(
        'renders Monday workout title, count, and exercise list in exact order',
        (WidgetTester tester) async {
      final monday = DateTime(2026, 11, 9);
      await tester.pumpWidget(createTestSubject(selectedDate: monday));
      await tester.pumpAndSettle();

      expect(find.text('Back + Forearms'), findsOneWidget);
      // 6 exercises + 2 daily optional extras.
      expect(find.text('8 exercises'), findsOneWidget);
      expect(find.textContaining('Monday'), findsOneWidget);

      // Deadlift is the first card.
      final firstCard =
          tester.widget<ExerciseCard>(find.byType(ExerciseCard).first);
      expect(firstCard.index, 1);
      expect(firstCard.exercise.name, 'Deadlift');
      expect(
        find.text(
          'PRIMARY: Gluteus Maximus (Glutes), Hamstrings, Spinal Erectors (Lower Back)',
        ),
        findsOneWidget,
      );
      expect(find.text('3 Sets × 3–5 Reps'), findsOneWidget);
      expect(
        find.text('Technique-focused. Go heavy only after medical clearance.'),
        findsOneWidget,
      );

      expect(find.text('Lat Pulldown'), findsOneWidget);
      expect(find.text('Dumbbell Row / Seated Cable Row'), findsOneWidget);
      expect(find.text('Chest-Supported Dumbbell Row'), findsNothing);
      expect(find.text('Seated Row'), findsNothing);
      expect(find.text('Straight-Arm Pulldown'), findsOneWidget);
      expect(find.text('Wrist Curl'), findsOneWidget);
      expect(find.text('Reverse Wrist Curl'), findsOneWidget);

      // Daily optional exercises, each shown once and tagged OPTIONAL.
      expect(find.text('Push-Ups'), findsOneWidget);
      expect(find.text('Pull-Ups'), findsOneWidget);
      expect(find.text('OPTIONAL'), findsNWidgets(2));
      expect(find.text('Suggested: 1 Set × 10–15 Reps'), findsOneWidget);
      expect(find.text('Suggested: 1 Set × 3–5 Reps'), findsOneWidget);
    });

    testWidgets(
        'renders Tuesday cards with sets × reps, intensity and targets',
        (WidgetTester tester) async {
      final tuesday = DateTime(2026, 11, 10);
      await tester.pumpWidget(createTestSubject(selectedDate: tuesday));
      await tester.pumpAndSettle();

      expect(find.text('Chest + Shoulders'), findsOneWidget);
      expect(find.text('8 exercises'), findsOneWidget);
      expect(find.text('Incline Dumbbell Press'), findsOneWidget);
      expect(find.text('Incline Smith Machine Press'), findsNothing);
      expect(find.text('Flat Bench Press'), findsOneWidget);

      expect(find.text('3 Sets × 6–10 Reps'), findsOneWidget);
      expect(find.text('2 Sets × 8–12 Reps'), findsOneWidget);
      expect(find.text('3 Sets × 12–20 Reps'), findsOneWidget);
      expect(
        find.text(
          'PRIMARY: Upper Chest (Clavicular Head of Pectoralis Major)',
        ),
        findsOneWidget,
      );

      // Intensity tags: 1 heavy, 3 moderate (incl. none optional), 2 light,
      // plus the two optional extras (moderate).
      expect(find.text('HEAVY'), findsOneWidget);
      expect(find.text('MODERATE'), findsNWidgets(5));
      expect(find.text('LIGHT'), findsNWidgets(2));
      expect(
        find.text('SECONDARY: Anterior Deltoids (Front Delts), Triceps'),
        findsWidgets,
      );

      // Only the two daily optional exercises are tagged OPTIONAL.
      expect(find.text('OPTIONAL'), findsNWidgets(2));
    });

    testWidgets(
        'empty bodyweight is not treated as 0 kg and does not default to 0.0',
        (WidgetTester tester) async {
      final monday = DateTime(2026, 11, 9);
      await tester.pumpWidget(createTestSubject(selectedDate: monday));
      await tester.pumpAndSettle();

      expect(find.text('Bodyweight'), findsOneWidget);
      expect(find.text(' kg'), findsOneWidget);

      expect(find.text('0.0'), findsNothing);
      expect(find.text('0.0 kg'), findsNothing);
      expect(find.text('0 kg'), findsNothing);

      expect(find.text('--'), findsOneWidget);

      final recordedWeight =
          InMemoryBodyweightRepository.instance.getWeightForDate(monday);
      expect(recordedWeight, isNull);
      expect(recordedWeight == 0.0, isFalse);
    });

    testWidgets(
        'bodyweight input accepts decimal kg and stores it in in-memory repository',
        (WidgetTester tester) async {
      final monday = DateTime(2026, 11, 9);
      await tester.pumpWidget(createTestSubject(selectedDate: monday));
      await tester.pumpAndSettle();

      final textField = find.byType(TextField);
      expect(textField, findsOneWidget);

      await tester.enterText(textField, '61.5');
      await tester.pumpAndSettle();

      expect(find.text('61.5'), findsOneWidget);

      final recordedWeight =
          InMemoryBodyweightRepository.instance.getWeightForDate(monday);
      expect(recordedWeight, equals(61.5));

      await tester.enterText(textField, '');
      await tester.pumpAndSettle();

      expect(
        InMemoryBodyweightRepository.instance.getWeightForDate(monday),
        isNull,
      );
    });

    testWidgets(
        'displays No previous data when no history exists for exercises',
        (WidgetTester tester) async {
      final monday = DateTime(2026, 11, 9);
      await tester.pumpWidget(createTestSubject(selectedDate: monday));
      await tester.pumpAndSettle();

      expect(find.text('No previous data'), findsWidgets);
    });

    testWidgets(
        'displays Last Session, 2 Sessions Ago, and Progressive Overload suggestion when history exists',
        (WidgetTester tester) async {
      final twoWeeksAgoMonday = DateTime(2026, 10, 26);
      final oneWeekAgoMonday = DateTime(2026, 11, 2);

      InMemoryWorkoutSessionRepository.instance.saveSession(
        WorkoutSession(
          id: 'mon-26',
          date: twoWeeksAgoMonday,
          weekday: DateTime.monday,
          workoutName: 'Back + Forearms',
          exerciseSets: {
            'Deadlift': const [
              WorkoutSet(
                id: 'd1',
                weightKg: 100.0,
                reps: 8,
                easyReps: 3,
                mediumReps: 4,
                hardReps: 1,
              ),
              WorkoutSet(
                id: 'd2',
                weightKg: 100.0,
                reps: 8,
                easyReps: 3,
                mediumReps: 4,
                hardReps: 1,
              ),
            ],
          },
        ),
      );

      InMemoryWorkoutSessionRepository.instance.saveSession(
        WorkoutSession(
          id: 'mon-02',
          date: oneWeekAgoMonday,
          weekday: DateTime.monday,
          workoutName: 'Back + Forearms',
          exerciseSets: {
            'Deadlift': const [
              WorkoutSet(
                id: 'd3',
                weightKg: 105.0,
                reps: 8,
                easyReps: 2,
                mediumReps: 5,
                hardReps: 1,
              ),
              WorkoutSet(
                id: 'd4',
                weightKg: 105.0,
                reps: 8,
                easyReps: 2,
                mediumReps: 5,
                hardReps: 1,
              ),
            ],
          },
        ),
      );

      final currentMonday = DateTime(2026, 11, 9);
      await tester.pumpWidget(createTestSubject(selectedDate: currentMonday));
      await tester.pumpAndSettle();

      expect(find.text('105 kg × 8 × 2 sets'), findsOneWidget);
      expect(find.text('100 kg × 8 × 2 sets'), findsOneWidget);
      expect(find.text('↑ Increase weight next session'), findsOneWidget);
    });

    testWidgets(
        'completing workout with logged sets saves session and triggers PR banner when baseline is beaten',
        (WidgetTester tester) async {
      // Seed prior baseline Monday session with 100 kg x 8 Deadlift
      InMemoryWorkoutSessionRepository.instance.saveSession(
        WorkoutSession(
          id: 'mon-prev',
          date: DateTime(2026, 11, 2),
          weekday: DateTime.monday,
          workoutName: 'Back + Forearms',
          exerciseSets: {
            'Deadlift': const [
              WorkoutSet(
                id: 'dl-prev',
                weightKg: 100.0,
                reps: 8,
                easyReps: 2,
                mediumReps: 4,
                hardReps: 2,
              ),
            ],
          },
        ),
      );

      final monday = DateTime(2026, 11, 9);
      InMemoryLogRepository.instance.addSet(
        'Deadlift',
        const WorkoutSet(
          id: 'dl-today',
          weightKg: 110.0,
          reps: 6,
          easyReps: 1,
          mediumReps: 3,
          hardReps: 2,
        ),
      );

      await tester.pumpWidget(createTestSubject(selectedDate: monday));
      await tester.pumpAndSettle();

      final completeButton =
          find.widgetWithText(ElevatedButton, 'Complete Workout');
      expect(completeButton, findsOneWidget);

      await tester.ensureVisible(completeButton);
      await tester.tap(completeButton);
      await tester.pumpAndSettle();

      expect(find.text('Workout Completed ✓'), findsOneWidget);
      expect(find.text('🔥 New Personal Record'), findsOneWidget);

      final allSessions =
          InMemoryWorkoutSessionRepository.instance.getAllSessions();
      expect(allSessions.length, 2);
      expect(allSessions.first.workoutName, 'Back + Forearms');
      expect(
        allSessions.first.exerciseSets['Deadlift']!.first.weightKg,
        110.0,
      );

      // Optional exercises were skipped and did not block completion.
      expect(allSessions.first.exerciseSets.containsKey('Push-Ups'), isFalse);
      expect(allSessions.first.exerciseSets.containsKey('Pull-Ups'), isFalse);

      final achievements =
          InMemoryAchievementRepository.instance.getAllAchievements();
      expect(achievements.length, 1);
      expect(achievements.first.exerciseName, 'Deadlift');
      expect(achievements.first.weightKg, 110.0);
    });

    testWidgets('sets logged for an optional exercise are saved normally',
        (WidgetTester tester) async {
      final thursday = DateTime(2026, 11, 12);
      InMemoryLogRepository.instance.addSet(
        'Push-Ups',
        const WorkoutSet(
          id: 'pu-today',
          weightKg: 0,
          reps: 12,
          easyReps: 6,
          mediumReps: 4,
          hardReps: 2,
        ),
      );

      await tester.pumpWidget(createTestSubject(selectedDate: thursday));
      await tester.pumpAndSettle();

      expect(find.text('1 set logged'), findsOneWidget);

      final completeButton =
          find.widgetWithText(ElevatedButton, 'Complete Workout');
      await tester.ensureVisible(completeButton);
      await tester.tap(completeButton);
      await tester.pumpAndSettle();

      expect(find.text('Workout Completed ✓'), findsOneWidget);
      final session =
          InMemoryWorkoutSessionRepository.instance.getAllSessions().single;
      expect(session.workoutName, 'Legs');
      expect(session.exerciseSets['Push-Ups']!.single.reps, 12);
    });

    testWidgets('Wednesday shows the week\'s arm-day order and label',
        (WidgetTester tester) async {
      // Phone width, so exercise cards are in a single column.
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;

      // 2026-11-18 is in ISO week 47 (odd): Week A, triceps first.
      await tester.pumpWidget(
          createTestSubject(selectedDate: DateTime(2026, 11, 18)));
      await tester.pumpAndSettle();
      expect(find.text('Biceps + Triceps'), findsOneWidget);
      expect(find.text('Week A – Triceps first'), findsOneWidget);
      expect(top('Triceps Pushdown'), lessThan(top('Preacher Curl')));
      expect(top('Lying Dumbbell Triceps Extension'),
          lessThan(top('Preacher Curl')));

      // 2026-11-25 is in ISO week 48 (even): Week B, biceps first.
      await tester.pumpWidget(
          createTestSubject(selectedDate: DateTime(2026, 11, 25)));
      await tester.pumpAndSettle();
      expect(find.text('Week B – Biceps first'), findsOneWidget);
      expect(top('Hammer Curl'), lessThan(top('Triceps Pushdown')));
      expect(top('Preacher Curl'), lessThan(top('Triceps Pushdown')));

      // Other days have a fixed order and no label.
      await tester.pumpWidget(
          createTestSubject(selectedDate: DateTime(2026, 11, 23)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('workout_order_label')), findsNothing);
    });

    testWidgets('Sunday is a rest day with only optional extras',
        (WidgetTester tester) async {
      final sunday = DateTime(2026, 11, 15);
      await tester.pumpWidget(createTestSubject(selectedDate: sunday));
      await tester.pumpAndSettle();

      expect(find.text('Complete Rest'), findsOneWidget);
      expect(find.text('Rest day'), findsOneWidget);
      expect(find.text('Recovery day'), findsOneWidget);
      expect(find.text('OPTIONAL EXTRAS'), findsOneWidget);
      expect(find.text("TODAY'S WORKOUT"), findsNothing);
      expect(find.text('OPTIONAL'), findsNWidgets(2));

      final cards = tester
          .widgetList<ExerciseCard>(find.byType(ExerciseCard))
          .map((c) => c.exercise);
      expect(cards.map((e) => e.name), ['Push-Ups', 'Pull-Ups']);
      expect(cards.every((e) => e.isOptional), isTrue);
    });

    testWidgets(
        'Thursday comparisons still find sessions saved under the old "Legs + Abs" title',
        (WidgetTester tester) async {
      InMemoryWorkoutSessionRepository.instance.saveSession(
        WorkoutSession(
          id: 'thu-prev',
          date: DateTime(2026, 11, 5),
          weekday: DateTime.thursday,
          workoutName: 'Legs + Abs',
          exerciseSets: {
            'Barbell Back Squat': const [
              WorkoutSet(
                id: 'sq-prev',
                weightKg: 90,
                reps: 6,
                easyReps: 2,
                mediumReps: 3,
                hardReps: 1,
              ),
            ],
          },
        ),
      );

      final thursday = DateTime(2026, 11, 12);
      await tester.pumpWidget(createTestSubject(selectedDate: thursday));
      await tester.pumpAndSettle();

      expect(find.text('Legs'), findsOneWidget);
      expect(find.text('90 kg × 6 (1 set)'), findsOneWidget);
    });

    testWidgets(
        'navigating to yesterday with prev button switches to yesterday and jump_today returns',
        (WidgetTester tester) async {
      final thursday = DateTime(2026, 11, 12);
      await tester.pumpWidget(createTestSubject(selectedDate: thursday));
      await tester.pumpAndSettle();

      expect(find.text('Legs'), findsOneWidget);
      expect(find.text('TODAY'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('prev_day_button')));
      await tester.pumpAndSettle();

      expect(find.text('Biceps + Triceps'), findsOneWidget);
      expect(find.text('YESTERDAY'), findsOneWidget);
      expect(find.byKey(const ValueKey('jump_today_button')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('jump_today_button')));
      await tester.pumpAndSettle();

      expect(find.text('Legs'), findsOneWidget);
      expect(find.text('TODAY'), findsOneWidget);
    });

    testWidgets('deleting past workout from Today screen removes session',
        (WidgetTester tester) async {
      final wednesday = DateTime(2026, 11, 11);
      final wedSession = WorkoutSession(
        id: WorkoutSession.sessionIdFor(wednesday, DateTime.wednesday),
        date: wednesday,
        weekday: DateTime.wednesday,
        workoutName: 'Biceps + Triceps',
        exerciseSets: {
          'Barbell Curl': const [
            WorkoutSet(
              id: 's1',
              weightKg: 20,
              reps: 10,
              easyReps: 5,
              mediumReps: 3,
              hardReps: 2,
            ),
          ],
        },
      );
      InMemoryWorkoutSessionRepository.instance.saveSession(wedSession);

      final thursday = DateTime(2026, 11, 12);
      await tester.pumpWidget(createTestSubject(selectedDate: thursday));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('prev_day_button')));
      await tester.pumpAndSettle();

      expect(find.text('Biceps + Triceps'), findsOneWidget);
      final deleteButton = find.byKey(const ValueKey('delete_past_workout_button'));
      expect(deleteButton, findsOneWidget);

      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      expect(find.text('Delete this workout?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(
        InMemoryWorkoutSessionRepository.instance.getAllSessions(),
        isEmpty,
      );
    });
  });
}
