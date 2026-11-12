import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/models/achievement.dart';
import 'package:workout_tracker/features/achievements/domain/services/personal_record_service.dart';
import 'package:workout_tracker/features/achievements/presentation/screens/achievements_screen.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

void main() {
  final sessionRepo = InMemoryWorkoutSessionRepository.instance;
  final achievementRepo = InMemoryAchievementRepository.instance;
  const prService = PersonalRecordService.instance;

  setUp(() {
    sessionRepo.clear();
    achievementRepo.clear();
  });

  group('Rep Effort Breakdown Domain Validation Tests', () {
    test('validates 8 + 7 + 5 = 20 as valid', () {
      expect(
        WorkoutSet.validateEffortBreakdown(
          totalReps: 20,
          easyReps: 8,
          mediumReps: 7,
          hardReps: 5,
        ),
        isNull,
      );
      const validSet = WorkoutSet(
        id: 's1',
        weightKg: 25,
        reps: 20,
        easyReps: 8,
        mediumReps: 7,
        hardReps: 5,
      );
      expect(validSet.hasValidEffortBreakdown, isTrue);
      expect(validSet.breakdownSum, 20);
      expect(validSet.volume, 500);
    });

    test('validates 20 + 0 + 0 = 20 as valid (zero buckets allowed)', () {
      expect(
        WorkoutSet.validateEffortBreakdown(
          totalReps: 20,
          easyReps: 20,
          mediumReps: 0,
          hardReps: 0,
        ),
        isNull,
      );
    });

    test('rejects 10 + 8 + 5 != 20 breakdown', () {
      final error = WorkoutSet.validateEffortBreakdown(
        totalReps: 20,
        easyReps: 10,
        mediumReps: 8,
        hardReps: 5,
      );
      expect(error, isNotNull);
      expect(error, contains('23'));
      expect(error, contains('20'));
    });
  });

  group('Personal Record Detection & Immutable Achievement History Tests', () {
    test('detects Weight PR when exceeding previous max weight and stores exact date', () {
      final oct28 = DateTime(2026, 10, 28);
      final nov12 = DateTime(2026, 11, 12);

      final s1 = WorkoutSession(
        id: 's-oct28',
        date: oct28,
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': const [
            WorkoutSet(
              id: 'dl1',
              weightKg: 100,
              reps: 8,
              easyReps: 2,
              mediumReps: 4,
              hardReps: 2,
            ),
          ],
        },
      );
      sessionRepo.saveSession(s1);

      // First session acts as baseline -> no PR
      final baselinePRs = prService.evaluateAndRecordSessionPRs(
        completedSession: s1,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );
      expect(baselinePRs, isEmpty);

      final s2 = WorkoutSession(
        id: 's-nov12',
        date: nov12,
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': const [
            WorkoutSet(
              id: 'dl2',
              weightKg: 105,
              reps: 8,
              easyReps: 1,
              mediumReps: 4,
              hardReps: 3,
            ),
          ],
        },
      );
      sessionRepo.saveSession(s2);

      final recordedPRs = prService.evaluateAndRecordSessionPRs(
        completedSession: s2,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );

      expect(recordedPRs.length, 1);
      final pr = recordedPRs.first;
      expect(pr.type, AchievementType.weightPR);
      expect(pr.exerciseName, 'Deadlift');
      expect(pr.weightKg, 105);
      expect(pr.reps, 8);
      expect(pr.date, DateTime(2026, 11, 12));
      expect(pr.previousBest, '100 kg × 8');
    });

    test('detects Rep PR when beating previous reps at the same weight', () {
      sessionRepo.saveSession(
        WorkoutSession(
          id: 's1',
          date: DateTime(2026, 11, 3),
          weekday: DateTime.tuesday,
          workoutName: 'Chest + Shoulders',
          exerciseSets: {
            'Flat Bench Press': const [
              WorkoutSet(
                id: 'bp1',
                weightKg: 60,
                reps: 10,
                easyReps: 3,
                mediumReps: 5,
                hardReps: 2,
              ),
            ],
          },
        ),
      );

      final s2 = WorkoutSession(
        id: 's2',
        date: DateTime(2026, 11, 10),
        weekday: DateTime.tuesday,
        workoutName: 'Chest + Shoulders',
        exerciseSets: {
          'Flat Bench Press': const [
            WorkoutSet(
              id: 'bp2',
              weightKg: 60,
              reps: 12,
              easyReps: 3,
              mediumReps: 5,
              hardReps: 4,
            ),
          ],
        },
      );
      sessionRepo.saveSession(s2);

      final prs = prService.evaluateAndRecordSessionPRs(
        completedSession: s2,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );

      expect(prs.length, 1);
      expect(prs.first.type, AchievementType.repPR);
      expect(prs.first.weightKg, 60);
      expect(prs.first.reps, 12);
      expect(prs.first.previousBest, '60 kg × 10');
      expect(prs.first.date, DateTime(2026, 11, 10));
    });

    test('detects Volume PR when highest single-set volume occurs cleanly', () {
      sessionRepo.saveSession(
        WorkoutSession(
          id: 's1',
          date: DateTime(2026, 11, 1),
          weekday: DateTime.monday,
          workoutName: 'Back + Forearms',
          exerciseSets: {
            'Lat Pulldown': const [
              WorkoutSet(
                id: 'lp1',
                weightKg: 100,
                reps: 5,
                easyReps: 0,
                mediumReps: 2,
                hardReps: 3,
              ),
              WorkoutSet(
                id: 'lp2',
                weightKg: 60,
                reps: 10,
                easyReps: 4,
                mediumReps: 4,
                hardReps: 2,
              ),
            ],
          },
        ),
      );

      final s2 = WorkoutSession(
        id: 's2',
        date: DateTime(2026, 11, 8),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Lat Pulldown': const [
            WorkoutSet(
              id: 'lp3',
              weightKg: 80,
              reps: 8,
              easyReps: 2,
              mediumReps: 4,
              hardReps: 2,
            ),
          ],
        },
      );
      sessionRepo.saveSession(s2);

      final prs = prService.evaluateAndRecordSessionPRs(
        completedSession: s2,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );

      expect(prs.length, 1);
      expect(prs.first.type, AchievementType.volumePR);
      expect(prs.first.volume, 640);
    });

    test('produces no achievement when performance does not beat prior best', () {
      sessionRepo.saveSession(
        WorkoutSession(
          id: 's1',
          date: DateTime(2026, 11, 2),
          weekday: DateTime.monday,
          workoutName: 'Back + Forearms',
          exerciseSets: {
            'Deadlift': const [
              WorkoutSet(
                id: 'd1',
                weightKg: 100,
                reps: 8,
                easyReps: 2,
                mediumReps: 4,
                hardReps: 2,
              ),
            ],
          },
        ),
      );

      final s2 = WorkoutSession(
        id: 's2',
        date: DateTime(2026, 11, 9),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': const [
            WorkoutSet(
              id: 'd2',
              weightKg: 95,
              reps: 8,
              easyReps: 3,
              mediumReps: 4,
              hardReps: 1,
            ),
          ],
        },
      );
      sessionRepo.saveSession(s2);

      final prs = prService.evaluateAndRecordSessionPRs(
        completedSession: s2,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );

      expect(prs, isEmpty);
      expect(achievementRepo.getAllAchievements(), isEmpty);
    });

    test('achievement history preserves all prior PRs when a subsequent PR is earned', () {
      final s1 = WorkoutSession(
        id: 's1',
        date: DateTime(2026, 10, 10),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': const [
            WorkoutSet(
              id: 'd1',
              weightKg: 95,
              reps: 8,
              easyReps: 2,
              mediumReps: 4,
              hardReps: 2,
            ),
          ],
        },
      );
      sessionRepo.saveSession(s1);
      prService.evaluateAndRecordSessionPRs(
        completedSession: s1,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );

      final s2 = WorkoutSession(
        id: 's2',
        date: DateTime(2026, 10, 28),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': const [
            WorkoutSet(
              id: 'd2',
              weightKg: 100,
              reps: 8,
              easyReps: 1,
              mediumReps: 4,
              hardReps: 3,
            ),
          ],
        },
      );
      sessionRepo.saveSession(s2);
      prService.evaluateAndRecordSessionPRs(
        completedSession: s2,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );

      final s3 = WorkoutSession(
        id: 's3',
        date: DateTime(2026, 11, 12),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': const [
            WorkoutSet(
              id: 'd3',
              weightKg: 105,
              reps: 8,
              easyReps: 0,
              mediumReps: 3,
              hardReps: 5,
            ),
          ],
        },
      );
      sessionRepo.saveSession(s3);
      prService.evaluateAndRecordSessionPRs(
        completedSession: s3,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );

      // Re-running completion check on same session does not duplicate records
      final duplicateRun = prService.evaluateAndRecordSessionPRs(
        completedSession: s3,
        sessionRepository: sessionRepo,
        achievementRepository: achievementRepo,
      );
      expect(duplicateRun, isEmpty);

      final timeline = achievementRepo.getAchievementsForExercise('Deadlift');
      expect(timeline.length, 2);
      // Ordered newest first
      expect(timeline[0].weightKg, 105);
      expect(timeline[0].date, DateTime(2026, 11, 12));
      expect(timeline[0].previousBest, '100 kg × 8');

      expect(timeline[1].weightKg, 100);
      expect(timeline[1].date, DateTime(2026, 10, 28));
      expect(timeline[1].previousBest, '95 kg × 8');
    });
  });

  group('Achievements UI & Exercise PR History Timeline Widget Tests', () {
    testWidgets(
        'AchievementsScreen lists records and opens ExercisePrHistoryScreen keeping old PRs visible',
        (tester) async {
      achievementRepo.addAchievements([
        Achievement(
          id: 'pr-old',
          exerciseId: 'deadlift',
          exerciseName: 'Deadlift',
          type: AchievementType.weightPR,
          weightKg: 100,
          reps: 8,
          volume: 800,
          date: DateTime(2026, 10, 28),
          previousBest: '95 kg × 8',
          sourceSessionId: 's2',
        ),
        Achievement(
          id: 'pr-new',
          exerciseId: 'deadlift',
          exerciseName: 'Deadlift',
          type: AchievementType.weightPR,
          weightKg: 105,
          reps: 8,
          volume: 840,
          date: DateTime(2026, 11, 12),
          previousBest: '100 kg × 8',
          sourceSessionId: 's3',
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: AchievementsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ACHIEVEMENTS'), findsOneWidget);
      expect(find.text('Personal Records'), findsOneWidget);
      expect(find.text('PERSONAL RECORD'), findsNWidgets(2));
      expect(find.text('105 kg × 8 reps'), findsOneWidget);
      expect(find.text('100 kg × 8 reps'), findsOneWidget);
      expect(find.text('Nov 12, 2026'), findsOneWidget);
      expect(find.text('Oct 28, 2026'), findsOneWidget);
      expect(find.text('Previous: 100 kg × 8'), findsOneWidget);
      expect(find.text('Previous: 95 kg × 8'), findsOneWidget);

      // Tap newest PR card to inspect per-exercise PR history
      await tester.tap(find.text('105 kg × 8 reps'));
      await tester.pumpAndSettle();

      expect(find.text('PR HISTORY'), findsOneWidget);
      expect(find.text('Deadlift'), findsOneWidget);
      expect(find.text('NEW PR'), findsOneWidget);
      expect(find.text('Previous PR'), findsOneWidget);
      expect(find.text('105 kg × 8 reps'), findsOneWidget);
      expect(find.text('100 kg × 8 reps'), findsOneWidget);
    });
  });
}
