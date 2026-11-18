import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/database/app_database.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/persistence/storage/drift_storage.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/models/achievement.dart';
import 'package:workout_tracker/features/achievements/domain/services/personal_record_service.dart';
import 'package:workout_tracker/features/history/presentation/screens/history_session_detail_screen.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/exercise_equipment.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/domain/services/equipment_preferences.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/logging/presentation/widgets/rest_timer_card.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/daily_workout.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';
import 'package:workout_tracker/features/workouts/domain/services/session_editor.dart';

WorkoutSet _set(
  String id,
  double kg,
  int reps, {
  ExerciseEquipment? equipment,
}) => WorkoutSet(
  id: id,
  weightKg: kg,
  reps: reps,
  easyReps: reps - 2,
  mediumReps: 1,
  hardReps: 1,
  equipment: equipment,
);

DateTime _daysAgo(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - days);
}

/// A day in the last week whose plan has two exercises without equipment
/// choices (so their sets are stored under the plain exercise name).
(DateTime, DailyWorkout, Exercise, Exercise) _pastTrainingDay() {
  for (var days = 1; days <= SessionEditor.editableDays; days++) {
    final date = _daysAgo(days);
    final workout = WorkoutSchedule.getWorkoutForDate(date);
    final plain = workout.exercises
        .where((e) => ExerciseEquipment.optionsFor(e.name).isEmpty)
        .toList();
    if (plain.length >= 2) return (date, workout, plain[0], plain[1]);
  }
  throw StateError('No training day with two plain exercises this week');
}

WorkoutSession _session(
  DateTime date,
  DailyWorkout workout,
  Map<String, List<WorkoutSet>> sets,
) => WorkoutSession(
  id: WorkoutSession.sessionIdFor(date, workout.weekday),
  date: date,
  weekday: workout.weekday,
  workoutName: workout.title,
  exerciseSets: sets,
);

/// Same workout, compared by content.
void _expectSameWorkout(WorkoutSession? actual, WorkoutSession expected) {
  expect(actual, isNotNull);
  expect(
    (actual!.id, actual.date, actual.weekday, actual.workoutName),
    (expected.id, expected.date, expected.weekday, expected.workoutName),
  );
  expect(actual.exerciseSets.keys, unorderedEquals(expected.exerciseSets.keys));
  for (final entry in expected.exerciseSets.entries) {
    expect(actual.exerciseSets[entry.key], entry.value, reason: entry.key);
  }
}

void main() {
  final sessions = InMemoryWorkoutSessionRepository.instance;
  final records = InMemoryAchievementRepository.instance;
  final logs = InMemoryLogRepository.instance;

  void clearAll() {
    sessions.clear();
    records.clear();
    logs.clear();
    RestTimer.instance.resetForTest();
    EquipmentPreferences.instance.resetForTest();
  }

  setUp(clearAll);
  tearDown(clearAll);

  group('Which workouts can be edited', () {
    final now = DateTime(2026, 11, 19, 21, 30); // Thursday evening

    test('past days before today, including earlier weeks', () {
      expect(SessionEditor.canEdit(DateTime(2026, 11, 18), now: now), isTrue);
      expect(
        SessionEditor.canEdit(DateTime(2026, 11, 12), now: now),
        isTrue,
        reason: 'same weekday last week',
      );
      expect(
        SessionEditor.canEdit(DateTime(2026, 11, 11), now: now),
        isTrue,
        reason: 'more than 1 week ago',
      );
    });

    test('not today, the future, or older than editableDays', () {
      expect(SessionEditor.canEdit(DateTime(2026, 11, 19), now: now), isFalse);
      expect(SessionEditor.canEdit(DateTime(2026, 11, 20), now: now), isFalse);
      expect(
        SessionEditor.canEdit(
          DateTime(2026, 11, 19).subtract(
            const Duration(days: SessionEditor.editableDays + 1),
          ),
          now: now,
        ),
        isFalse,
      );
    });
  });

  group('SessionEditor', () {
    final original = WorkoutSession(
      id: 's',
      date: DateTime(2026, 11, 16),
      weekday: 1,
      workoutName: 'Biceps + Triceps',
      exerciseSets: {
        'Preacher Curl — Dumbbell': [
          _set('d', 12, 10, equipment: ExerciseEquipment.dumbbell),
        ],
        'Preacher Curl — Barbell': [
          _set('b', 30, 8, equipment: ExerciseEquipment.barbell),
        ],
        'Triceps Pushdown': [_set('t', 25, 12)],
      },
    );

    test('without changes it rebuilds exactly the saved workout', () {
      final editor = SessionEditor(original);
      expect(editor.getSetsForExercise('Preacher Curl').map((s) => s.id), [
        'd',
        'b',
      ]);
      expect(editor.totalSets, 3);
      expect(editor.hasChanges, isFalse);
      _expectSameWorkout(editor.buildSession(), original);
    });

    test('changes stay in the copy; equipment histories stay apart', () {
      final editor = SessionEditor(original);
      editor.addSet(
        'Preacher Curl',
        _set('b2', 32.5, 6, equipment: ExerciseEquipment.barbell),
      );
      editor.updateSet('Triceps Pushdown', _set('t', 27.5, 12));
      editor.deleteSet('Preacher Curl', 'd');
      expect(editor.hasChanges, isTrue);

      final edited = editor.buildSession();
      expect(edited.id, original.id);
      expect(edited.date, original.date);
      expect(
        edited.exerciseSets.keys,
        unorderedEquals(['Preacher Curl — Barbell', 'Triceps Pushdown']),
      );
      expect(edited.getSetsForExercise('Preacher Curl — Barbell').length, 2);
      expect(
        edited.getSetsForExercise('Triceps Pushdown').single.weightKg,
        27.5,
      );
      // The saved workout itself is untouched.
      expect(
        original.getSetsForExercise('Preacher Curl — Dumbbell'),
        hasLength(1),
      );
    });

    test('undoing a change means nothing to save', () {
      final editor = SessionEditor(original);
      editor.updateSet('Triceps Pushdown', _set('t', 27.5, 12));
      editor.updateSet('Triceps Pushdown', _set('t', 25, 12));
      expect(editor.hasChanges, isFalse);
    });
  });

  group('Personal records after an edit', () {
    WorkoutSession deadlift(String id, DateTime date, double kg) =>
        WorkoutSession(
          id: id,
          date: date,
          weekday: date.weekday,
          workoutName: 'Back + Forearms',
          exerciseSets: {
            'Deadlift': [_set('$id-1', kg, 5)],
          },
        );

    void complete(WorkoutSession s) {
      sessions.saveSession(s);
      PersonalRecordService.instance.evaluateAndRecordSessionPRs(
        completedSession: s,
        sessionRepository: sessions,
        achievementRepository: records,
      );
    }

    void saveEdit(WorkoutSession s) {
      sessions.saveSession(s);
      PersonalRecordService.instance.recalculateFrom(
        from: s.date,
        sessionRepository: sessions,
        achievementRepository: records,
      );
    }

    test('raising an earlier workout removes a later record it beats', () {
      final first = deadlift('w1', DateTime(2026, 11, 2), 100);
      final second = deadlift('w2', DateTime(2026, 11, 9), 105);
      complete(first);
      complete(second);
      expect(
        records.getAchievementsForSession('w2').map((a) => a.type),
        contains(AchievementType.weightPR),
      );

      final editor = SessionEditor(first)
        ..updateSet('Deadlift', _set('w1-1', 110, 5));
      saveEdit(editor.buildSession());

      expect(records.getAchievementsForSession('w2'), isEmpty);
      expect(
        records.getAchievementsForSession('w1'),
        isEmpty,
        reason: 'the first workout is the baseline',
      );
    });

    test('an edit that beats the previous best becomes a record', () {
      complete(deadlift('w1', DateTime(2026, 11, 2), 100));
      final second = deadlift('w2', DateTime(2026, 11, 9), 100);
      complete(second);
      expect(records.getAchievementsForSession('w2'), isEmpty);

      final editor = SessionEditor(second)
        ..updateSet('Deadlift', _set('w2-1', 102.5, 5));
      saveEdit(editor.buildSession());

      final pr = records.getAchievementsForSession('w2').single;
      expect(pr.type, AchievementType.weightPR);
      expect(pr.weightKg, 102.5);
      expect(pr.previousBest, '100 kg × 5');
    });
  });

  group('Saving on the device', () {
    late Directory dir;
    final service = PersistenceService.instance;

    setUp(() async {
      await service.shutdownForTest();
      dir = await Directory.systemTemp.createTemp('edit_past_test');
    });
    tearDown(() async {
      await service.shutdownForTest();
      await dir.delete(recursive: true);
    });

    Future<void> launch() async {
      await service.shutdownForTest();
      clearAll();
      final storage = DriftStorage(
        AppDatabase(NativeDatabase(File('${dir.path}/app.sqlite'))),
        backupDirectory: () async => Directory('${dir.path}/backups'),
      );
      await storage.open();
      await service.init(storage: storage);
    }

    test('an edited workout is kept after the app restarts', () async {
      await launch();
      final original = WorkoutSession(
        id: 'session-x',
        date: _daysAgo(2),
        weekday: _daysAgo(2).weekday,
        workoutName: 'Chest + Shoulders',
        exerciseSets: {
          'Flat Bench Press': [_set('a', 60, 8), _set('b', 60, 7)],
          'Lateral Raise': [_set('c', 8, 15)],
        },
      );
      sessions.saveSession(original);
      await service.saveNow();

      final editor = SessionEditor(original)
        ..deleteSet('Lateral Raise', 'c')
        ..updateSet('Flat Bench Press', _set('b', 62.5, 6))
        ..addSet('Flat Bench Press', _set('d', 55, 10));
      final edited = editor.buildSession();
      sessions.saveSession(edited);
      await service.saveNow();

      await launch();
      _expectSameWorkout(sessions.getSessionById('session-x'), edited);
      expect(sessions.getSessionById('session-x')!.exercises, [
        'Flat Bench Press',
      ]);
    });
  });

  group('Edit workout screens', () {
    Future<void> pump(WidgetTester tester, WorkoutSession session) async {
      tester.view.physicalSize = const Size(400, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: HistorySessionDetailScreen(session: session),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      final finder = find.text(text).last;
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      final finder = find.byKey(ValueKey(key));
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester, String key, String text) async {
      await tester.enterText(find.byKey(ValueKey(key)), text);
      await tester.pump();
    }

    Future<void> addSet(WidgetTester tester, String kg, String reps) async {
      await enter(tester, 'weight_input', kg);
      await enter(tester, 'total_reps_input', reps);
      await enter(tester, 'easy_reps_input', '${int.parse(reps) - 2}');
      await enter(tester, 'medium_reps_input', '1');
      await enter(tester, 'hard_reps_input', '1');
      await tapText(tester, 'Add Set');
    }

    Future<void> leaveExercise(WidgetTester tester) async {
      final back = find.byIcon(Icons.arrow_back_rounded);
      await tester.ensureVisible(back);
      await tester.tap(back);
      await tester.pumpAndSettle();
    }

    testWidgets('change a set, add a set and a missed exercise, then save', (
      tester,
    ) async {
      final (date, workout, first, second) = _pastTrainingDay();
      final session = _session(date, workout, {
        first.name: [_set('a', 40, 10), _set('b', 40, 9)],
      });
      sessions.saveSession(session);
      await pump(tester, session);

      await tapKey(tester, 'edit_workout_button');
      expect(find.textContaining('EDIT WORKOUT'), findsOneWidget);
      expect(find.text('2 sets logged'), findsOneWidget);
      expect(
        find.text('No sets logged'),
        findsWidgets,
        reason: '${second.name} was not logged that day',
      );

      // Change set 1 of the first exercise and add a third set.
      await tapKey(tester, 'edit_exercise_${first.name}');
      expect(find.byKey(const ValueKey('editing_past_chip')), findsOneWidget);
      expect(find.byType(RestTimerCard), findsNothing);
      await tester.tap(find.text('Edit').first);
      await tester.pumpAndSettle();
      await enter(tester, 'edit_total_reps_input', '12');
      await enter(tester, 'edit_easy_reps_input', '10');
      await tapText(tester, 'Save Changes');
      await addSet(tester, '42.5', '8');
      expect(find.text('CURRENT SETS (3)'), findsOneWidget);
      await leaveExercise(tester);

      // Add the exercise that was missed that day.
      await tapKey(tester, 'edit_exercise_${second.name}');
      await addSet(tester, '20', '12');
      await leaveExercise(tester);

      expect(find.text('Unsaved changes'), findsOneWidget);
      expect(
        sessions.getSessionById(session.id),
        session,
        reason: 'nothing is saved before Save changes',
      );

      await tapText(tester, 'Save changes');

      final saved = sessions.getSessionById(session.id)!;
      final firstSets = saved.getSetsForExercise(first.name);
      expect(firstSets.map((s) => (s.weightKg, s.reps)), [
        (40.0, 12),
        (40.0, 9),
        (42.5, 8),
      ]);
      expect(saved.getSetsForExercise(second.name).single.weightKg, 20);
      expect(saved.date, session.date);
      expect(logs.getAllSets(), isEmpty, reason: "today's sets untouched");
      expect(RestTimer.instance.isRunning, isFalse);

      // Back on the workout, showing the saved version.
      expect(find.text('4 sets'), findsOneWidget);
      expect(find.text('Saved changes to ${workout.title}.'), findsOneWidget);
    });

    testWidgets('leaving without saving asks, and discards the changes', (
      tester,
    ) async {
      final (date, workout, first, _) = _pastTrainingDay();
      final session = _session(date, workout, {
        first.name: [_set('a', 40, 10), _set('b', 40, 9)],
      });
      sessions.saveSession(session);
      await pump(tester, session);

      await tapKey(tester, 'edit_workout_button');
      await tapKey(tester, 'edit_exercise_${first.name}');
      await tapText(tester, 'Delete');
      await leaveExercise(tester);
      expect(find.text('1 set'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tapText(tester, 'Keep editing');
      expect(find.textContaining('EDIT WORKOUT'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapText(tester, 'Discard');
      expect(find.textContaining('EDIT WORKOUT'), findsNothing);
      expect(sessions.getSessionById(session.id), session);
      expect(find.text('2 sets'), findsOneWidget);
    });

    testWidgets('a workout cannot be saved with no sets', (tester) async {
      final (date, workout, first, _) = _pastTrainingDay();
      final session = _session(date, workout, {
        first.name: [_set('a', 40, 10)],
      });
      sessions.saveSession(session);
      await pump(tester, session);

      await tapKey(tester, 'edit_workout_button');
      await tapKey(tester, 'edit_exercise_${first.name}');
      await tapText(tester, 'Delete');
      await leaveExercise(tester);
      await tapText(tester, 'Save changes');

      expect(
        find.textContaining('A workout needs at least one set'),
        findsOneWidget,
      );
      expect(sessions.getSessionById(session.id), session);
    });

    testWidgets('older workouts and today are not edited here', (tester) async {
      final old = WorkoutSession(
        id: 'old',
        date: _daysAgo(SessionEditor.editableDays + 1),
        weekday: _daysAgo(SessionEditor.editableDays + 1).weekday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': [_set('a', 100, 5)],
        },
      );
      await pump(tester, old);
      expect(find.byKey(const ValueKey('edit_workout_button')), findsNothing);
      expect(
        find.text(
          'Only workouts from the last ${SessionEditor.editableDays} days can be edited.',
        ),
        findsOneWidget,
      );

      final today = WorkoutSession(
        id: 'today',
        date: _daysAgo(0),
        weekday: _daysAgo(0).weekday,
        workoutName: 'Back + Forearms',
        exerciseSets: {
          'Deadlift': [_set('a', 100, 5)],
        },
      );
      await tester.pumpWidget(const SizedBox());
      await pump(tester, today);
      expect(find.byKey(const ValueKey('edit_workout_button')), findsNothing);
      expect(find.textContaining("To change today's workout"), findsOneWidget);
    });
  });
}
