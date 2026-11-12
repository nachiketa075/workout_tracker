import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/progression_suggestion.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';
import 'package:workout_tracker/features/workouts/domain/services/progression_suggestion_service.dart';

void main() {
  final sessionRepo = InMemoryWorkoutSessionRepository.instance;
  const progressionService = ProgressionSuggestionService.instance;

  setUp(() {
    sessionRepo.clear();
  });

  group('Session History & Progressive Overload Tests', () {
    test('1. Creating a workout session exposes records and day identifier', () {
      final session = WorkoutSession(
        id: 'session-1',
        date: DateTime(2026, 11, 4),
        weekday: DateTime.wednesday,
        workoutName: 'Biceps + Triceps',
        exerciseSets: {
          'Barbell Curl': const [
            WorkoutSet(
              id: 's1',
              weightKg: 20.0,
              reps: 10,
              easyReps: 4,
              mediumReps: 4,
              hardReps: 2,
            ),
            WorkoutSet(
              id: 's2',
              weightKg: 20.0,
              reps: 10,
              easyReps: 3,
              mediumReps: 5,
              hardReps: 2,
            ),
          ],
        },
      );

      expect(session.id, 'session-1');
      expect(session.date, DateTime(2026, 11, 4));
      expect(session.weekday, DateTime.wednesday);
      expect(session.workoutName, 'Biceps + Triceps');
      expect(session.workoutDayIdentifier, 'weekday_3_biceps + triceps');
      expect(session.exercises, ['Barbell Curl']);
      expect(session.exerciseRecords.length, 1);
      expect(session.exerciseRecords.first.exerciseName, 'Barbell Curl');
      expect(session.totalSets, 2);
      expect(session.hasExercise('Barbell Curl'), isTrue);
      expect(session.hasExercise('Triceps Pushdown'), isFalse);
      expect(session.getSetsForExercise('Barbell Curl').length, 2);
    });

    test('2. Saving logged sets into the correct session', () {
      final session = WorkoutSession.fromExerciseRecords(
        id: 'session-wednesday',
        date: DateTime(2026, 11, 4),
        weekday: DateTime.wednesday,
        workoutName: 'Biceps + Triceps',
        exerciseRecords: const [
          WorkoutExerciseRecord(
            exerciseName: 'Barbell Curl',
            sets: [
              WorkoutSet(
                id: 'bc1',
                weightKg: 20.0,
                reps: 10,
                easyReps: 4,
                mediumReps: 4,
                hardReps: 2,
              ),
            ],
          ),
          WorkoutExerciseRecord(
            exerciseName: 'Hammer Curl',
            sets: [
              WorkoutSet(
                id: 'hc1',
                weightKg: 12.5,
                reps: 12,
                easyReps: 8,
                mediumReps: 4,
                hardReps: 0,
              ),
            ],
          ),
        ],
      );

      sessionRepo.saveSession(session);

      final retrieved = sessionRepo.getSessionById('session-wednesday');
      expect(retrieved, isNotNull);
      expect(retrieved!.workoutName, 'Biceps + Triceps');
      expect(retrieved.exerciseSets['Barbell Curl']!.first.weightKg, 20.0);
      expect(retrieved.exerciseSets['Hammer Curl']!.first.weightKg, 12.5);
    });

    test('3. Finding the previous and second-previous matching sessions while excluding other days', () {
      final twoWeeksAgoMonday = WorkoutSession(
        id: 'mon-oct26',
        date: DateTime(2026, 10, 26),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {},
      );
      final oneWeekAgoMonday = WorkoutSession(
        id: 'mon-nov02',
        date: DateTime(2026, 11, 2),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {},
      );
      final fridayBackSession = WorkoutSession(
        id: 'fri-nov06',
        date: DateTime(2026, 11, 6),
        weekday: DateTime.friday,
        workoutName: 'Back + Rear Delts',
        exerciseSets: {},
      );
      final currentMonday = WorkoutSession(
        id: 'mon-nov09',
        date: DateTime(2026, 11, 9),
        weekday: DateTime.monday,
        workoutName: 'Back + Forearms',
        exerciseSets: {},
      );

      sessionRepo.saveSession(twoWeeksAgoMonday);
      sessionRepo.saveSession(oneWeekAgoMonday);
      sessionRepo.saveSession(fridayBackSession);
      sessionRepo.saveSession(currentMonday);

      final window = sessionRepo.getSessionHistoryWindow(
        workoutName: 'Back + Forearms',
        weekday: DateTime.monday,
        referenceDate: DateTime(2026, 11, 9),
      );

      expect(window.current?.id, 'mon-nov09');
      expect(window.previous?.id, 'mon-nov02');
      expect(window.twoSessionsAgo?.id, 'mon-oct26');
    });

    test('4. Finding the second previous matching workout session directly', () {
      final twoWeeksAgo = WorkoutSession(
        id: 'session-oct28',
        date: DateTime(2026, 10, 28),
        weekday: DateTime.wednesday,
        workoutName: 'Biceps + Triceps',
        exerciseSets: {},
      );

      final oneWeekAgo = WorkoutSession(
        id: 'session-nov04',
        date: DateTime(2026, 11, 4),
        weekday: DateTime.wednesday,
        workoutName: 'Biceps + Triceps',
        exerciseSets: {},
      );

      sessionRepo.saveSession(twoWeeksAgo);
      sessionRepo.saveSession(oneWeekAgo);

      final currentDate = DateTime(2026, 11, 11);

      final secondPrevious = sessionRepo.getSecondPreviousSession(
        workoutName: 'Biceps + Triceps',
        weekday: DateTime.wednesday,
        beforeDate: currentDate,
      );

      expect(secondPrevious, isNotNull);
      expect(secondPrevious!.id, 'session-oct28');
      expect(secondPrevious.date, DateTime(2026, 10, 28));
    });

    test('5. Comparing exercise performance across matching sessions', () {
      final session2Ago = WorkoutSession(
        id: 'session-2ago',
        date: DateTime(2026, 10, 28),
        weekday: DateTime.wednesday,
        workoutName: 'Biceps + Triceps',
        exerciseSets: {
          'Barbell Curl': const [
            WorkoutSet(
              id: '1',
              weightKg: 17.5,
              reps: 10,
              easyReps: 8,
              mediumReps: 2,
              hardReps: 0,
            ),
            WorkoutSet(
              id: '2',
              weightKg: 17.5,
              reps: 10,
              easyReps: 7,
              mediumReps: 3,
              hardReps: 0,
            ),
            WorkoutSet(
              id: '3',
              weightKg: 17.5,
              reps: 10,
              easyReps: 4,
              mediumReps: 5,
              hardReps: 1,
            ),
          ],
        },
      );

      final sessionLast = WorkoutSession(
        id: 'session-last',
        date: DateTime(2026, 11, 4),
        weekday: DateTime.wednesday,
        workoutName: 'Biceps + Triceps',
        exerciseSets: {
          'Barbell Curl': const [
            WorkoutSet(
              id: '4',
              weightKg: 20.0,
              reps: 10,
              easyReps: 3,
              mediumReps: 5,
              hardReps: 2,
            ),
            WorkoutSet(
              id: '5',
              weightKg: 20.0,
              reps: 10,
              easyReps: 3,
              mediumReps: 5,
              hardReps: 2,
            ),
            WorkoutSet(
              id: '6',
              weightKg: 20.0,
              reps: 10,
              easyReps: 2,
              mediumReps: 6,
              hardReps: 2,
            ),
          ],
        },
      );

      sessionRepo.saveSession(session2Ago);
      sessionRepo.saveSession(sessionLast);

      final comparison = progressionService.compareExerciseHistory(
        exerciseName: 'Barbell Curl',
        workoutName: 'Biceps + Triceps',
        weekday: DateTime.wednesday,
        currentDate: DateTime(2026, 11, 11),
        sessionRepository: sessionRepo,
      );

      expect(comparison.hasLastSession, isTrue);
      expect(comparison.hasSecondLastSession, isTrue);
      expect(comparison.lastSessionSummary, '20 kg × 10 × 3 sets');
      expect(comparison.secondLastSessionSummary, '17.5 kg × 10 × 3 sets');
    });

    test('6. Generating an increase suggestion', () {
      const lastSets = [
        WorkoutSet(
          id: '1',
          weightKg: 20.0,
          reps: 10,
          easyReps: 4,
          mediumReps: 5,
          hardReps: 1,
        ),
        WorkoutSet(
          id: '2',
          weightKg: 20.0,
          reps: 10,
          easyReps: 6,
          mediumReps: 4,
          hardReps: 0,
        ),
      ];

      const prevSets = [
        WorkoutSet(
          id: '3',
          weightKg: 17.5,
          reps: 10,
          easyReps: 3,
          mediumReps: 5,
          hardReps: 2,
        ),
        WorkoutSet(
          id: '4',
          weightKg: 17.5,
          reps: 10,
          easyReps: 3,
          mediumReps: 5,
          hardReps: 2,
        ),
      ];

      final suggestion = progressionService.evaluateProgression(
        lastSessionSets: lastSets,
        secondLastSessionSets: prevSets,
      );

      expect(suggestion.trend, ProgressionTrend.increase);
      expect(suggestion.arrow, '↑');
      expect(suggestion.formatted, '↑ Increase weight next session');
    });

    test('7. Generating a maintain suggestion when sets were predominantly hard', () {
      const lastSets = [
        WorkoutSet(
          id: '1',
          weightKg: 20.0,
          reps: 10,
          easyReps: 1,
          mediumReps: 2,
          hardReps: 7,
        ),
        WorkoutSet(
          id: '2',
          weightKg: 20.0,
          reps: 10,
          easyReps: 0,
          mediumReps: 3,
          hardReps: 7,
        ),
      ];

      const prevSets = [
        WorkoutSet(
          id: '3',
          weightKg: 20.0,
          reps: 10,
          easyReps: 3,
          mediumReps: 5,
          hardReps: 2,
        ),
        WorkoutSet(
          id: '4',
          weightKg: 20.0,
          reps: 10,
          easyReps: 3,
          mediumReps: 5,
          hardReps: 2,
        ),
      ];

      final suggestion = progressionService.evaluateProgression(
        lastSessionSets: lastSets,
        secondLastSessionSets: prevSets,
      );

      expect(suggestion.trend, ProgressionTrend.maintain);
      expect(suggestion.arrow, '→');
      expect(suggestion.formatted, '→ Maintain weight');
    });

    test('8. Generating a reduce/recover suggestion', () {
      const lastSets = [
        WorkoutSet(
          id: '1',
          weightKg: 80.0,
          reps: 8,
          easyReps: 0,
          mediumReps: 2,
          hardReps: 6,
        ),
      ];

      const prevSets = [
        WorkoutSet(
          id: '2',
          weightKg: 100.0,
          reps: 10,
          easyReps: 3,
          mediumReps: 5,
          hardReps: 2,
        ),
      ];

      final suggestion = progressionService.evaluateProgression(
        lastSessionSets: lastSets,
        secondLastSessionSets: prevSets,
      );

      expect(suggestion.trend, ProgressionTrend.reduce);
      expect(suggestion.arrow, '↓');
      expect(
        suggestion.formatted,
        '↓ Consider maintaining/reducing weight and focus on form',
      );
    });

    test('9. Handling no previous history', () {
      final suggestion = progressionService.evaluateProgression(
        lastSessionSets: null,
        secondLastSessionSets: null,
      );

      expect(suggestion.trend, ProgressionTrend.none);
      expect(suggestion.message, 'No previous data');
      expect(suggestion.formatted, 'No previous data');

      final emptyComparison = progressionService.compareExerciseHistory(
        exerciseName: 'Preacher Curl',
        workoutName: 'Biceps + Triceps',
        weekday: DateTime.wednesday,
        currentDate: DateTime(2026, 11, 11),
        sessionRepository: sessionRepo,
      );

      expect(emptyComparison.hasLastSession, isFalse);
      expect(emptyComparison.hasSecondLastSession, isFalse);
      expect(emptyComparison.suggestion, ProgressionSuggestion.noData);
    });

    test('10. Handling only one previous session', () {
      const lastSets = [
        WorkoutSet(
          id: '1',
          weightKg: 20.0,
          reps: 10,
          easyReps: 3,
          mediumReps: 5,
          hardReps: 2,
        ),
      ];

      final suggestion = progressionService.evaluateProgression(
        lastSessionSets: lastSets,
        secondLastSessionSets: null,
      );

      expect(suggestion.trend, ProgressionTrend.maintain);
      expect(suggestion.formatted, '→ Maintain weight');

      final sessionLast = WorkoutSession(
        id: 'session-single',
        date: DateTime(2026, 11, 4),
        weekday: DateTime.wednesday,
        workoutName: 'Biceps + Triceps',
        exerciseSets: {
          'Barbell Curl': lastSets,
        },
      );
      sessionRepo.saveSession(sessionLast);

      final comparison = progressionService.compareExerciseHistory(
        exerciseName: 'Barbell Curl',
        workoutName: 'Biceps + Triceps',
        weekday: DateTime.wednesday,
        currentDate: DateTime(2026, 11, 11),
        sessionRepository: sessionRepo,
      );

      expect(comparison.hasLastSession, isTrue);
      expect(comparison.hasSecondLastSession, isFalse);
      expect(comparison.lastSessionSummary, '20 kg × 10 (1 set)');
      expect(comparison.secondLastSessionSummary, 'No data');
      expect(comparison.suggestion, ProgressionSuggestion.maintain);
    });

    test('11. Ensuring current incomplete session is not treated as previous history', () {
      final currentDate = DateTime(2026, 11, 11);

      sessionRepo.saveSession(
        WorkoutSession(
          id: 'session-nov04',
          date: DateTime(2026, 11, 4),
          weekday: DateTime.wednesday,
          workoutName: 'Biceps + Triceps',
          exerciseSets: {
            'Barbell Curl': const [
              WorkoutSet(
                id: 'old',
                weightKg: 20.0,
                reps: 10,
                easyReps: 3,
                mediumReps: 5,
                hardReps: 2,
              ),
            ],
          },
        ),
      );

      final previousSessions = sessionRepo.getPreviousSessionsForWorkout(
        workoutName: 'Biceps + Triceps',
        weekday: DateTime.wednesday,
        beforeDate: currentDate,
      );

      expect(previousSessions.length, 1);
      expect(previousSessions.first.id, 'session-nov04');

      sessionRepo.saveSession(
        WorkoutSession(
          id: 'session-nov11-today',
          date: currentDate,
          weekday: DateTime.wednesday,
          workoutName: 'Biceps + Triceps',
          exerciseSets: {
            'Barbell Curl': const [
              WorkoutSet(
                id: 'today',
                weightKg: 25.0,
                reps: 10,
                easyReps: 3,
                mediumReps: 5,
                hardReps: 2,
              ),
            ],
          },
        ),
      );

      final prevAfterTodayComplete = sessionRepo.getPreviousSessionsForWorkout(
        workoutName: 'Biceps + Triceps',
        weekday: DateTime.wednesday,
        beforeDate: currentDate,
      );

      expect(prevAfterTodayComplete.length, 1);
      expect(prevAfterTodayComplete.first.id, 'session-nov04');
      expect(
        prevAfterTodayComplete.any((s) => s.id == 'session-nov11-today'),
        isFalse,
      );
    });
  });
}
