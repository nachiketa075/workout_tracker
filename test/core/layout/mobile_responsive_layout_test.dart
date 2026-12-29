import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/app.dart';
import 'package:workout_tracker/core/theme/app_colors.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/core/widgets/premium_card.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/models/achievement.dart';
import 'package:workout_tracker/features/achievements/presentation/screens/achievements_screen.dart';
import 'package:workout_tracker/features/achievements/presentation/screens/exercise_pr_history_screen.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/presentation/screens/exercise_logging_screen.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/today/presentation/screens/today_screen.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';
import 'package:workout_tracker/features/today/domain/today_active_day.dart';

void main() {
  setUp(() {
    TodayActiveDay.forget();
    InMemoryBodyweightRepository.instance.clear();
    InMemoryWorkoutSessionRepository.instance.clear();
    InMemoryAchievementRepository.instance.clear();
    InMemoryLogRepository.instance.clear();
    ThemeNotifier.instance.reset();
  });

  tearDown(() {
    ThemeNotifier.instance.reset();
  });

  group('Light Mobile-First Layout & Viewport Responsiveness', () {
    testWidgets(
      'TodayScreen renders light theme hierarchy and status labels on 360x780 Android viewport',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // Wednesday 2026-11-11: Biceps + Triceps (5 exercises + 2 optional), Week B
        final wednesday = DateTime(2026, 11, 11);
        InMemoryLogRepository.instance.addSet(
          'Barbell Curl',
          const WorkoutSet(
            id: 'set-curl-1',
            weightKg: 20,
            reps: 10,
            easyReps: 3,
            mediumReps: 5,
            hardReps: 2,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.currentTheme,
            home: TodayScreen(selectedDate: wednesday),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('TODAY'), findsOneWidget);
        expect(find.text('Wednesday, Nov 11'), findsOneWidget);
        expect(find.text('Biceps + Triceps'), findsOneWidget);
        // Optional extras are added manually, so 5 are listed.
        expect(find.text('5 exercises'), findsOneWidget);
        expect(find.byKey(const ValueKey('add_extras_card')), findsOneWidget);
        expect(find.text("Today's check-in"), findsOneWidget);
        expect(find.text("TODAY'S WORKOUT"), findsOneWidget);
        expect(find.text('01'), findsOneWidget);
        expect(find.text('Barbell Curl'), findsOneWidget);
        expect(find.text('No sets logged'), findsWidgets);
        expect(find.text('1 set logged'), findsOneWidget);

        expect(AppColors.background, const Color(0xFFF6F8FC));
        expect(AppColors.surface, const Color(0xFFFFFFFF));

        final firstCardRect = tester.getRect(find.byType(PremiumCard).first);
        expect(firstCardRect.width, closeTo(328.0, 1.0));
      },
    );

    testWidgets(
      'TodayScreen fits 320x640 extra-narrow phone without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final wednesday = DateTime(2026, 11, 11);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.currentTheme,
            home: TodayScreen(selectedDate: wednesday),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Bodyweight'), findsOneWidget);
        expect(find.text('Barbell Curl'), findsOneWidget);
      },
    );

    testWidgets(
      'ExerciseLoggingScreen and EditSetBottomSheet fit narrow 320x640 phone without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        const exercise = Exercise(
          name: 'Overhead Triceps Extension',
          targetMuscle: 'Triceps',
          isOptional: true,
        );

        InMemoryLogRepository.instance.addSet(
          exercise.name,
          const WorkoutSet(
            id: 'ext-1',
            weightKg: 17.5,
            reps: 12,
            easyReps: 4,
            mediumReps: 4,
            hardReps: 4,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.currentTheme,
            home: ExerciseLoggingScreen(exercise: exercise),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('EXERCISE'), findsOneWidget);
        expect(find.text('CURRENT SETS (1)'), findsOneWidget);

        await tester.ensureVisible(find.byTooltip('Edit Set'));
        await tester.tap(find.byTooltip('Edit Set'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Edit Set 1'), findsOneWidget);
      },
    );

    testWidgets(
      'AchievementsScreen and ExercisePrHistoryScreen fit 320x640 narrow phone without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        InMemoryAchievementRepository.instance.addAchievement(
          Achievement(
            id: 'pr-1',
            exerciseId: 'deadlift',
            exerciseName: 'Deadlift',
            type: AchievementType.weightPR,
            weightKg: 105,
            reps: 8,
            volume: 840,
            date: DateTime(2026, 11, 12),
            previousBest: '100 kg × 8',
            sourceSessionId: 's1',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.currentTheme,
            home: AchievementsScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Personal Records'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.currentTheme,
            home: ExercisePrHistoryScreen(exerciseName: 'Deadlift'),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('PR HISTORY'), findsOneWidget);
      },
    );

    testWidgets(
      'All 5 navigation tabs render cleanly on 360x780 phone without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(const WorkoutTrackerApp());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byIcon(Icons.calendar_month_outlined));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('HISTORY'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.trending_up_outlined));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('PROGRESS'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.menu_book_outlined));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Training Guide'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('SETTINGS'), findsOneWidget);
        expect(find.text('App Information'), findsOneWidget);
        expect(find.text('7-day'), findsOneWidget);
      },
    );

    testWidgets(
      'Wide viewport (1280x800) uses two-column exercise layout instead of tiny centered island',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(const WorkoutTrackerApp());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final card1Rect = tester.getRect(find.byType(PremiumCard).at(1));
        final card2Rect = tester.getRect(find.byType(PremiumCard).at(2));
        expect(card1Rect.top, closeTo(card2Rect.top, 2.0));
        expect(card1Rect.left, lessThan(card2Rect.left));
      },
    );
  });
}
