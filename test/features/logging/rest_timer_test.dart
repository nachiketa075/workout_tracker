import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/logging/presentation/screens/exercise_logging_screen.dart';
import 'package:workout_tracker/features/logging/presentation/widgets/rest_timer_card.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';

void main() {
  final timer = RestTimer.instance;

  setUp(() {
    timer.resetForTest();
    InMemoryLogRepository.instance.clear();
    InMemoryWorkoutSessionRepository.instance.clear();
  });
  tearDown(timer.resetForTest);

  group('RestTimer', () {
    var now = DateTime(2026, 11, 15, 10);
    T at<T>(T Function() body) => withClock(Clock(() => now), body);

    setUp(() => now = DateTime(2026, 11, 15, 10));

    test('counts down from the preset using wall-clock time', () {
      at(timer.start);
      expect(at(() => timer.remaining), const Duration(seconds: 90));
      now = now.add(const Duration(seconds: 30));
      expect(at(() => timer.remaining), const Duration(seconds: 60));
      expect(at(() => timer.fractionLeft), closeTo(2 / 3, 0.001));
    });

    test('finishes once and reports it exactly once', () {
      at(timer.start);
      now = now.add(const Duration(seconds: 89));
      expect(at(timer.checkFinished), isFalse);
      now = now.add(const Duration(seconds: 2));
      expect(at(timer.checkFinished), isTrue);
      expect(timer.isFinished, isTrue);
      expect(timer.isRunning, isFalse);
      expect(at(timer.checkFinished), isFalse);
      expect(at(() => timer.remaining), Duration.zero);
    });

    test('pause freezes the time left and resume continues it', () {
      at(timer.start);
      now = now.add(const Duration(seconds: 20));
      at(timer.pause);
      now = now.add(const Duration(minutes: 5));
      expect(at(() => timer.remaining), const Duration(seconds: 70));
      at(timer.resume);
      now = now.add(const Duration(seconds: 10));
      expect(at(() => timer.remaining), const Duration(seconds: 60));
    });

    test('+15s extends a running or paused rest only', () {
      at(() => timer.addTime(const Duration(seconds: 15)));
      expect(timer.isActive, isFalse);

      at(timer.start);
      at(() => timer.addTime(const Duration(seconds: 15)));
      expect(at(() => timer.remaining), const Duration(seconds: 105));
      at(timer.pause);
      at(() => timer.addTime(const Duration(seconds: 15)));
      expect(at(() => timer.remaining), const Duration(seconds: 120));
    });

    test('choosing a preset restarts an active rest with the new length', () {
      at(() => timer.selectPreset(60));
      expect(timer.isActive, isFalse);
      expect(at(() => timer.remaining), const Duration(seconds: 60));

      at(timer.start);
      now = now.add(const Duration(seconds: 40));
      at(() => timer.selectPreset(180));
      expect(at(() => timer.remaining), const Duration(minutes: 3));
    });

    test('formats durations and presets', () {
      expect(RestTimer.format(const Duration(seconds: 90)), '1:30');
      expect(RestTimer.format(const Duration(milliseconds: 4200)), '0:05');
      expect(RestTimer.format(Duration.zero), '0:00');
      expect(RestTimer.presetLabel(60), '1m');
      expect(RestTimer.presetLabel(90), '90s');
      expect(RestTimer.presetLabel(120), '2m');
      expect(RestTimer.presetLabel(45), '45s');
    });
  });

  group('RestTimerCard', () {
    Widget card() => MaterialApp(
          theme: AppTheme.currentTheme,
          home: const Scaffold(
            body: SingleChildScrollView(child: RestTimerCard()),
          ),
        );

    String shown(WidgetTester tester) => tester
        .widget<Text>(find.byKey(const ValueKey('rest-timer-remaining')))
        .data!;

    testWidgets('start, count down, finish', (tester) async {
      await tester.pumpWidget(card());
      expect(shown(tester), '1:30');
      expect(find.text('Starts when you add a set'), findsOneWidget);

      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(find.text('Pause'), findsOneWidget);

      await tester.pump(const Duration(seconds: 30));
      expect(shown(tester), '1:00');

      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      expect(shown(tester), '0:00');
      expect(find.text('Rest over — next set!'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('pause, resume, +15s and reset', (tester) async {
      await tester.pumpWidget(card());
      await tester.tap(find.text('Start'));
      await tester.pump(const Duration(seconds: 10));

      await tester.tap(find.text('Pause'));
      await tester.pump(const Duration(seconds: 30));
      expect(shown(tester), '1:20');
      expect(find.text('Paused'), findsOneWidget);

      await tester.tap(find.text('+15s'));
      await tester.pump();
      expect(shown(tester), '1:35');

      await tester.tap(find.text('Resume'));
      await tester.pump(const Duration(seconds: 5));
      expect(shown(tester), '1:30');

      await tester.tap(find.byTooltip('Reset'));
      await tester.pump();
      expect(timer.isActive, isFalse);
      expect(shown(tester), '1:30');
    });

    testWidgets('preset chips change the rest length', (tester) async {
      await tester.pumpWidget(card());
      await tester.tap(find.text('2m'));
      await tester.pumpAndSettle();
      expect(shown(tester), '2:00');
      expect(timer.presetSeconds, 120);
    });

    testWidgets('adding a set starts the rest automatically', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: const ExerciseLoggingScreen(
            exercise: Exercise(name: 'Deadlift', targetMuscle: 'Back'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(timer.isRunning, isFalse);

      await tester.enterText(find.byType(TextField).at(0), '100');
      await tester.enterText(find.byType(TextField).at(1), '5');
      await tester.enterText(
        find.byKey(const ValueKey('easy_reps_input')),
        '5',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Set'));
      await tester.pump();

      expect(InMemoryLogRepository.instance.getSetsForExercise('Deadlift'),
          hasLength(1));
      expect(timer.isRunning, isTrue);
      timer.reset();
      await tester.pump();
    });
  });
}
