import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/logging/presentation/screens/exercise_logging_screen.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/today/presentation/screens/today_screen.dart';
import 'package:workout_tracker/features/today/presentation/widgets/exercise_card.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';
import 'package:workout_tracker/features/today/domain/today_active_day.dart';

Widget createTestSubject({DateTime? selectedDate}) {
  return MaterialApp(
    theme: AppTheme.currentTheme,
    home: TodayScreen(selectedDate: selectedDate),
  );
}

void main() {
  setUp(() {
    TodayActiveDay.forget();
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
      // Optional extras are not listed until they are added.
      expect(find.text('7 exercises'), findsOneWidget);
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
      expect(find.text('3 Sets × 5 Reps'), findsOneWidget);
      expect(
        find.text('Technique-focused. Go heavy only after medical clearance.'),
        findsOneWidget,
      );

      expect(
        tester
            .widgetList<ExerciseCard>(find.byType(ExerciseCard))
            .map((c) => c.exercise.name),
        [
          'Deadlift',
          'Pull-Ups',
          'Dumbbell Row / Seated Cable Row',
          'Lat Pulldown',
          'Wrist Curl',
          'Reverse Wrist Curl',
          'Plank',
        ],
      );
      expect(find.text('Chest-Supported Dumbbell Row'), findsNothing);
      expect(find.text('Seated Row'), findsNothing);
      expect(find.text('Straight-Arm Pulldown'), findsNothing);

      // Pull-Ups are part of Monday's workout.
      expect(find.text('4 Sets × 6–10 Reps'), findsOneWidget);
      // The plank is timed: its "reps" are seconds.
      expect(find.text('3 Sets × 30 sec'), findsOneWidget);
      expect(find.textContaining('sec Reps'), findsNothing);

      // Push-Ups stay an optional extra, offered as an "add" button.
      expect(find.text('OPTIONAL'), findsNothing);
      expect(find.text('Suggested: 1 Set × 10–15 Reps'), findsNothing);
      expect(find.byKey(const ValueKey('add_extra_Push-Ups')), findsOneWidget);
      expect(find.byKey(const ValueKey('add_extra_Pull-Ups')), findsNothing);
    });

    testWidgets('Saturday lists Push-Ups as part of the workout',
        (WidgetTester tester) async {
      final saturday = DateTime(2026, 11, 14);
      await tester.pumpWidget(createTestSubject(selectedDate: saturday));
      await tester.pumpAndSettle();

      expect(find.text('Chest + Shoulders'), findsOneWidget);
      expect(find.text('7 exercises'), findsOneWidget);
      expect(
        tester
            .widgetList<ExerciseCard>(find.byType(ExerciseCard))
            .map((c) => c.exercise.name),
        [
          'Flat Bench Press',
          'Incline Bench Press',
          'Push-Ups',
          'Dumbbell Shoulder Press',
          'Dumbbell Lateral Raise',
          'Walking Lunges',
          'Crunches',
        ],
      );
      expect(find.text('2 Sets × 10–20 Reps'), findsOneWidget);
      expect(find.text('Stop 1–2 reps before failure.'), findsOneWidget);
      expect(find.text('OPTIONAL'), findsNothing);
      expect(find.byKey(const ValueKey('add_extra_Push-Ups')), findsNothing);
      expect(find.byKey(const ValueKey('add_extra_Pull-Ups')), findsOneWidget);
    });

    testWidgets(
        'renders Tuesday cards with sets × reps, intensity and targets',
        (WidgetTester tester) async {
      final tuesday = DateTime(2026, 11, 10);
      await tester.pumpWidget(createTestSubject(selectedDate: tuesday));
      await tester.pumpAndSettle();

      expect(find.text('Chest + Shoulders'), findsOneWidget);
      expect(find.text('6 exercises'), findsOneWidget);
      expect(find.text('Incline Dumbbell Press'), findsOneWidget);
      expect(find.text('Incline Smith Machine Press'), findsNothing);
      expect(find.text('Flat Bench Press'), findsOneWidget);
      expect(find.text('Weighted Dips'), findsOneWidget);
      expect(find.text('Lying Leg Raise'), findsOneWidget);

      // Incline Dumbbell Press and Weighted Dips.
      expect(find.text('3 Sets × 6–10 Reps'), findsNWidgets(2));
      // Flat Bench Press and Dumbbell Shoulder Press.
      expect(find.text('3 Sets × 8–10 Reps'), findsNWidgets(2));
      expect(find.text('3 Sets × 12–15 Reps'), findsOneWidget);
      expect(find.text('3 Sets × 10–12 Reps'), findsOneWidget);
      expect(find.text('Not to failure.'), findsOneWidget);
      expect(
        find.text(
          'PRIMARY: Upper Chest (Clavicular Head of Pectoralis Major)',
        ),
        findsOneWidget,
      );

      // Intensity tags: 2 heavy, 2 moderate, 2 light (optional extras are
      // not listed until added).
      expect(find.text('HEAVY'), findsNWidgets(2));
      expect(find.text('MODERATE'), findsNWidgets(2));
      expect(find.text('LIGHT'), findsNWidgets(2));
      expect(
        find.text('SECONDARY: Anterior Deltoids (Front Delts), Triceps'),
        findsWidgets,
      );

      expect(find.text('OPTIONAL'), findsNothing);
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
      expect(find.text('5 exercises'), findsOneWidget);
      expect(top('Triceps Pushdown'), lessThan(top('Barbell Curl')));
      expect(top('Overhead Dumbbell Triceps Extension'),
          lessThan(top('Barbell Curl')));
      expect(top('Hammer Curl'), lessThan(top('Crunches')),
          reason: 'Crunches come last in Week A');

      // 2026-11-25 is in ISO week 48 (even): Week B, biceps first.
      await tester.pumpWidget(
          createTestSubject(selectedDate: DateTime(2026, 11, 25)));
      await tester.pumpAndSettle();
      expect(find.text('Week B – Biceps first'), findsOneWidget);
      expect(top('Hammer Curl'), lessThan(top('Triceps Pushdown')));
      expect(top('Barbell Curl'), lessThan(top('Triceps Pushdown')));
      expect(top('Overhead Dumbbell Triceps Extension'),
          lessThan(top('Crunches')),
          reason: 'Crunches come last in Week B');

      // Other days have a fixed order and no label.
      await tester.pumpWidget(
          createTestSubject(selectedDate: DateTime(2026, 11, 23)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('workout_order_label')), findsNothing);
    });

    testWidgets('Sunday is a rest day; optional extras are added manually',
        (WidgetTester tester) async {
      final sunday = DateTime(2026, 11, 15);
      await tester.pumpWidget(createTestSubject(selectedDate: sunday));
      await tester.pumpAndSettle();

      expect(find.text('Complete Rest'), findsOneWidget);
      expect(find.text('Rest day'), findsOneWidget);
      expect(find.text('Recovery day'), findsOneWidget);
      expect(find.text("TODAY'S WORKOUT"), findsNothing);
      // Nothing is listed until an extra is added.
      expect(find.byType(ExerciseCard), findsNothing);
      expect(find.byKey(const ValueKey('add_extra_Push-Ups')), findsOneWidget);
      expect(find.byKey(const ValueKey('add_extra_Pull-Ups')), findsOneWidget);
    });

    group('Optional extras are added manually', () {
      Future<void> logSet(WidgetTester tester, String reps) async {
        expect(find.byType(ExerciseLoggingScreen), findsOneWidget);
        await tester.enterText(
            find.byKey(const ValueKey('weight_input')), '0');
        await tester.enterText(
            find.byKey(const ValueKey('total_reps_input')), reps);
        await tester.enterText(
            find.byKey(const ValueKey('easy_reps_input')), reps);
        await tester.enterText(
            find.byKey(const ValueKey('medium_reps_input')), '0');
        await tester.enterText(
            find.byKey(const ValueKey('hard_reps_input')), '0');
        await tester.pump();
        final add = find.text('Add Set');
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pump();
        RestTimer.instance.resetForTest();
        final back = find.byIcon(Icons.arrow_back_rounded);
        await tester.ensureVisible(back);
        await tester.tap(back);
        await tester.pumpAndSettle();
      }

      Future<void> tapKey(WidgetTester tester, String key) async {
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
      }

      List<String> listed(WidgetTester tester) => tester
          .widgetList<ExerciseCard>(find.byType(ExerciseCard))
          .map((c) => c.exercise.name)
          .toList();

      tearDown(() => RestTimer.instance.resetForTest());

      testWidgets('adding Push-Ups today lists them and saves them',
          (WidgetTester tester) async {
        await tester.pumpWidget(
            createTestSubject(selectedDate: DateTime(2026, 11, 12)));
        await tester.pumpAndSettle();
        expect(listed(tester), isNot(contains('Push-Ups')));

        await tapKey(tester, 'add_extra_Push-Ups');
        await logSet(tester, '15');

        expect(listed(tester).last, 'Push-Ups');
        expect(find.text('7 exercises'), findsOneWidget);
        expect(find.byKey(const ValueKey('add_extra_Push-Ups')), findsNothing);
        expect(
            find.byKey(const ValueKey('add_extra_Pull-Ups')), findsOneWidget);

        final complete =
            find.widgetWithText(ElevatedButton, 'Complete Workout');
        await tester.ensureVisible(complete);
        await tester.tap(complete);
        await tester.pumpAndSettle();
        final session =
            InMemoryWorkoutSessionRepository.instance.getAllSessions().single;
        expect(session.exerciseSets['Push-Ups']!.single.reps, 15);
      });

      testWidgets('Friday lists only its six exercises, both extras free',
          (WidgetTester tester) async {
        await tester.pumpWidget(
            createTestSubject(selectedDate: DateTime(2026, 11, 13)));
        await tester.pumpAndSettle();
        expect(find.text('Back + Rear Delts'), findsOneWidget);
        expect(listed(tester), [
          'T-Bar Row',
          'Chin-Ups',
          'Seated Cable Row',
          'Dumbbell Rear Delt Fly',
          'Dumbbell Shrugs',
          'Hanging Knee Raise',
        ]);
        expect(find.text('6 exercises'), findsOneWidget);
        expect(find.byKey(const ValueKey('add_extra_Push-Ups')), findsOneWidget);
        expect(find.byKey(const ValueKey('add_extra_Pull-Ups')), findsOneWidget);
      });

      testWidgets('adding Pull-Ups to a past day saves them on that day',
          (WidgetTester tester) async {
        await tester.pumpWidget(
            createTestSubject(selectedDate: DateTime(2026, 11, 12)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('prev_day_button')));
        await tester.pumpAndSettle();
        expect(find.text('YESTERDAY'), findsOneWidget);

        await tapKey(tester, 'add_extra_Pull-Ups');
        expect(find.byKey(const ValueKey('editing_past_chip')), findsOneWidget);
        await logSet(tester, '8');

        final session = InMemoryWorkoutSessionRepository.instance
            .getAllSessions()
            .single;
        expect(session.date, DateTime(2026, 11, 11));
        expect(session.exerciseSets['Pull-Ups']!.single.reps, 8);
        expect(listed(tester), contains('Pull-Ups'));
        expect(InMemoryLogRepository.instance.getAllSets(), isEmpty,
            reason: "today's sets are untouched");
      });
    });

    group('Saving only what was done', () {
      WorkoutSet loggedAt(DateTime at, {double weightKg = 100}) => WorkoutSet(
            id: WorkoutSet.newId(now: at),
            weightKg: weightKg,
            reps: 5,
            easyReps: 1,
            mediumReps: 3,
            hardReps: 1,
          );

      Future<void> completeWorkout(WidgetTester tester) async {
        final completeButton =
            find.widgetWithText(ElevatedButton, 'Complete Workout');
        await tester.ensureVisible(completeButton);
        await tester.tap(completeButton);
        await tester.pump();
      }

      testWidgets('a part-done workout saves exactly the sets logged',
          (WidgetTester tester) async {
        final monday = DateTime(2026, 11, 9);
        final deadlift = loggedAt(DateTime(2026, 11, 9, 18));
        InMemoryLogRepository.instance.addSet('Deadlift', deadlift);

        await tester.pumpWidget(createTestSubject(selectedDate: monday));
        await tester.pumpAndSettle();
        await completeWorkout(tester);

        expect(
          find.textContaining('Saved "Back + Forearms" · 1 set · 1/7 exercises'),
          findsOneWidget,
        );
        final session =
            InMemoryWorkoutSessionRepository.instance.getAllSessions().single;
        expect(session.date, monday);
        expect(session.setIds, {deadlift.id});
      });

      testWidgets(
          "last week's sets left in the log are not saved again with today's workout",
          (WidgetTester tester) async {
        final lastMonday = DateTime(2026, 11, 2);
        final monday = DateTime(2026, 11, 9);
        final old = loggedAt(DateTime(2026, 11, 2, 18));
        InMemoryWorkoutSessionRepository.instance.saveSession(
          WorkoutSession(
            id: WorkoutSession.sessionIdFor(lastMonday, DateTime.monday),
            date: lastMonday,
            weekday: DateTime.monday,
            workoutName: 'Back + Forearms',
            exerciseSets: {
              'Deadlift': [old],
            },
          ),
        );
        // Completed last week, but still in the Today log (it used to be
        // kept there for good).
        InMemoryLogRepository.instance.addSet('Deadlift', old);
        final fresh = loggedAt(DateTime(2026, 11, 9, 18), weightKg: 105);
        InMemoryLogRepository.instance.addSet('Deadlift', fresh);

        await tester.pumpWidget(createTestSubject(selectedDate: monday));
        await tester.pumpAndSettle();

        // Only today's set counts as logged today.
        expect(find.text('1 set logged'), findsOneWidget);
        await completeWorkout(tester);

        final sessions =
            InMemoryWorkoutSessionRepository.instance.getAllSessions();
        expect(sessions.firstWhere((s) => s.date == monday).setIds,
            {fresh.id});
        expect(sessions.firstWhere((s) => s.date == lastMonday).setIds,
            {old.id});
      });

      testWidgets(
          'sets from a day that was never completed are saved to that day',
          (WidgetTester tester) async {
        // Some sets on Wednesday, then "Complete Workout" was never tapped.
        final curl = loggedAt(DateTime(2026, 11, 11, 19), weightKg: 20);
        InMemoryLogRepository.instance.addSet('Barbell Curl', curl);

        await tester.pumpWidget(
          createTestSubject(selectedDate: DateTime(2026, 11, 12)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final message = find.textContaining(
          "was saved as that day's Biceps + Triceps workout.",
        );
        expect(message, findsOneWidget);
        expect(tester.widget<Text>(message).data, startsWith('1 set logged on'));
        expect(tester.widget<Text>(message).data, contains('Nov 11'));
        final saved =
            InMemoryWorkoutSessionRepository.instance.getAllSessions().single;
        expect(saved.date, DateTime(2026, 11, 11));
        expect(saved.workoutName, 'Biceps + Triceps');
        expect(saved.setIds, {curl.id});
        expect(InMemoryLogRepository.instance.getAllSets(), isEmpty);
      });

      testWidgets(
          'when the app stays open past midnight, the new day starts empty',
          (WidgetTester tester) async {
        final wednesday = DateTime(2026, 11, 11);
        await tester.pumpWidget(createTestSubject(selectedDate: wednesday));
        await tester.pumpAndSettle();
        final curl = loggedAt(DateTime(2026, 11, 11, 23, 40), weightKg: 20);
        InMemoryLogRepository.instance.addSet('Barbell Curl', curl);

        // Midnight passes with the app open.
        await tester.pumpWidget(
          createTestSubject(selectedDate: DateTime(2026, 11, 12)),
        );
        await tester.pumpAndSettle();

        expect(find.text('TODAY'), findsOneWidget);
        expect(InMemoryLogRepository.instance.getAllSets(), isEmpty);
        final saved =
            InMemoryWorkoutSessionRepository.instance.getAllSessions().single;
        expect(saved.date, wednesday);
        expect(saved.setIds, {curl.id});
      });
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

    testWidgets(
        'keeps the chosen past day when the tab is rebuilt after a data change',
        (WidgetTester tester) async {
      // Saving an edit to a past workout bumps dataVersion, which rebuilds
      // every tab from scratch exactly as MainNavigationScreen does here.
      final thursday = DateTime(2026, 11, 12);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: ValueListenableBuilder<int>(
            valueListenable: DemoDataService.instance.dataVersion,
            builder: (context, version, _) => KeyedSubtree(
              key: ValueKey('tab-data-$version'),
              child: TodayScreen(selectedDate: thursday),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('prev_day_button')));
      await tester.pumpAndSettle();
      expect(find.text('YESTERDAY'), findsOneWidget);

      DemoDataService.instance.dataVersion.value++;
      await tester.pumpAndSettle();

      expect(find.text('YESTERDAY'), findsOneWidget);
      expect(find.text('Biceps + Triceps'), findsOneWidget);
      expect(find.text('TODAY'), findsNothing);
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
      // Its set is still in the Today log too.
      InMemoryLogRepository.instance.addSet(
        'Barbell Curl',
        wedSession.exerciseSets['Barbell Curl']!.single,
      );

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
      expect(InMemoryLogRepository.instance.getAllSets(), isEmpty,
          reason: 'a deleted workout never comes back from the Today log');
    });
  });
}
