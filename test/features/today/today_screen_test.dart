import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/today/presentation/screens/today_screen.dart';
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
      expect(find.text('7 exercises'), findsOneWidget);
      expect(find.textContaining('Monday'), findsOneWidget);

      expect(find.text('Pull-Ups'), findsOneWidget);
      expect(find.text('OPTIONAL'), findsOneWidget);
      expect(find.text('Lats / Upper Back'), findsOneWidget);

      expect(find.text('Deadlift'), findsOneWidget);
      expect(find.text('Back / Posterior Chain'), findsOneWidget);

      expect(find.text('Lat Pulldown'), findsOneWidget);
      expect(find.text('Seated Row'), findsOneWidget);
      expect(find.text('Straight-Arm Pulldown'), findsOneWidget);
      expect(find.text('Wrist Curl'), findsOneWidget);
      expect(find.text('Reverse Wrist Curl'), findsOneWidget);
    });

    testWidgets('renders Tuesday workout and does not show OPTIONAL badge',
        (WidgetTester tester) async {
      final tuesday = DateTime(2026, 11, 10);
      await tester.pumpWidget(createTestSubject(selectedDate: tuesday));
      await tester.pumpAndSettle();

      expect(find.text('Chest + Shoulders'), findsOneWidget);
      expect(find.text('6 exercises'), findsOneWidget);
      expect(find.text('Incline Dumbbell Press'), findsOneWidget);
      expect(find.text('Flat Bench Press'), findsOneWidget);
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

      final achievements =
          InMemoryAchievementRepository.instance.getAllAchievements();
      expect(achievements.length, 1);
      expect(achievements.first.exerciseName, 'Deadlift');
      expect(achievements.first.weightKg, 110.0);
    });
  });
}
