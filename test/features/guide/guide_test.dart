import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/app.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/guide/data/exercise_guide_content.dart';
import 'package:workout_tracker/features/guide/data/muscle_atlas.dart';
import 'package:workout_tracker/features/guide/domain/guide_catalog.dart';
import 'package:workout_tracker/features/guide/domain/muscle_group.dart';
import 'package:workout_tracker/features/guide/domain/muscle_region.dart';
import 'package:workout_tracker/features/guide/presentation/screens/exercise_guide_detail_screen.dart';
import 'package:workout_tracker/features/guide/presentation/screens/guide_screen.dart';
import 'package:workout_tracker/features/guide/presentation/screens/intensity_guide_screen.dart';
import 'package:workout_tracker/features/guide/presentation/screens/muscle_group_detail_screen.dart';
import 'package:workout_tracker/features/guide/presentation/widgets/muscle_map.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise_intensity.dart';

Widget _wrap(Widget screen) =>
    MaterialApp(theme: AppTheme.currentTheme, home: screen);

Future<void> _setSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  group('Guide data stays consistent with the workout plan', () {
    final planNames = {
      for (final day in WorkoutSchedule.weeklySchedule)
        for (final e in day.exercises) e.name,
    };

    test('every plan exercise has guide content, and no content is orphaned',
        () {
      for (final name in planNames) {
        final content = ExerciseGuideLibrary.forExercise(name);
        expect(content, isNotNull, reason: name);
        expect(content!.steps, isNotEmpty, reason: name);
        expect(content.focusCues, isNotEmpty, reason: name);
        expect(content.commonMistakes, isNotEmpty, reason: name);
        expect(content.safety, isNotEmpty, reason: name);
      }
      expect(ExerciseGuideLibrary.content.keys.toSet(), planNames);
    });

    test('catalog lists each plan exercise exactly once', () {
      final names = GuideCatalog.exercises.map((e) => e.name).toList();
      expect(names.toSet(), planNames);
      expect(names.length, planNames.length);
    });

    test('all twelve muscle groups are present', () {
      expect(MuscleAtlas.groups.map((g) => g.name), [
        'Chest',
        'Back',
        'Shoulders',
        'Biceps',
        'Triceps',
        'Forearms',
        'Quadriceps',
        'Hamstrings',
        'Glutes',
        'Adductors and Abductors',
        'Calves',
        'Abs and Core',
      ]);
      for (final group in MuscleAtlas.groups) {
        expect(group.muscles, isNotEmpty, reason: group.name);
        expect(group.techniqueTips, isNotEmpty, reason: group.name);
        expect(group.commonMistakes, isNotEmpty, reason: group.name);
      }
    });

    test('every muscle region is drawn on the diagrams', () {
      expect(MuscleMap.drawnRegions, MuscleRegion.values.toSet());
    });

    test('every exercise highlights at least one primary region', () {
      for (final exercise in GuideCatalog.exercises) {
        expect(exercise.primaryRegions, isNotEmpty, reason: exercise.name);
        expect(
          exercise.primaryRegions.intersection(exercise.secondaryRegions),
          isEmpty,
          reason: exercise.name,
        );
      }
    });

    test('muscle groups list plan exercises with the right involvement', () {
      final quads = {
        for (final (e, involvement)
            in GuideCatalog.exercisesFor(MuscleGroupId.quadriceps))
          e.name: involvement,
      };
      expect(quads['Leg Extension'], Involvement.primary);
      expect(quads['Leg Press'], Involvement.primary);
      expect(quads['Barbell Back Squat'], Involvement.primary);
      expect(quads['Deadlift'], Involvement.secondary);

      final chest = {
        for (final (e, involvement)
            in GuideCatalog.exercisesFor(MuscleGroupId.chest))
          e.name: involvement,
      };
      expect(chest['Incline Dumbbell Press'], Involvement.primary);
      expect(chest['Push-Ups'], Involvement.primary);
      expect(chest.containsKey('Lat Pulldown'), isFalse);
    });

    test('intensity lists come from the plan', () {
      expect(
        GuideCatalog.exercisesWithIntensity(ExerciseIntensity.heavy)
            .map((e) => e.name),
        ['Deadlift', 'Incline Dumbbell Press', 'Barbell Back Squat'],
      );
      final light = GuideCatalog.exercisesWithIntensity(ExerciseIntensity.light)
          .map((e) => e.name);
      expect(
        light,
        containsAll([
          'Dumbbell Lateral Raise',
          'Pec Deck Fly',
          'Reverse Pec Deck',
          'Wrist Curl',
          'Reverse Wrist Curl',
        ]),
      );
    });

    test('Push-Ups and Pull-Ups are listed as optional extras only', () {
      for (final (name, sets, reps) in [
        ('Push-Ups', 1, '10–15'),
        ('Pull-Ups', 1, '3–5'),
      ]) {
        final extra = GuideCatalog.exerciseNamed(name)!;
        final prescription = extra.prescriptions.single;
        expect(prescription.exercise.isOptional, isTrue, reason: name);
        expect(prescription.dayNames, [
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
          'Sunday',
        ], reason: name);
        expect((prescription.exercise.sets, prescription.exercise.reps),
            (sets, reps),
            reason: name);
      }
    });

    test('Lat Pulldown is one exercise scheduled on Monday and Friday', () {
      final pulldown = GuideCatalog.exerciseNamed('Lat Pulldown')!;
      final prescription = pulldown.prescriptions.single;
      expect(prescription.dayNames, ['Monday', 'Friday']);
      expect((prescription.exercise.sets, prescription.exercise.reps),
          (3, '8–12'));
    });

    test('the Guide lists no abs exercise', () {
      for (final exercise in GuideCatalog.exercises) {
        expect(exercise.primaryGroups, isNot(contains(MuscleGroupId.absCore)),
            reason: exercise.name);
      }
      expect(GuideCatalog.exercisesFor(MuscleGroupId.absCore)
          .where((e) => e.$2 == Involvement.primary), isEmpty);
    });
  });

  group('Guide screens', () {
    testWidgets('Guide is reachable from the app navigation', (tester) async {
      await _setSize(tester, const Size(390, 844));
      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();

      expect(find.text('Guide'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.menu_book_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Training Guide'), findsOneWidget);
      expect(find.text('TRAINING INTENSITY'), findsOneWidget);
      expect(find.text('MUSCLE ANATOMY'), findsOneWidget);
      expect(find.text('EXERCISE GUIDE'), findsOneWidget);
      for (final group in MuscleAtlas.groups) {
        expect(find.text(group.name), findsOneWidget, reason: group.name);
      }
    });

    testWidgets('Guide tab lists the plan by day and fits a 320px phone',
        (tester) async {
      await _setSize(tester, const Size(320, 640));
      await tester.pumpWidget(_wrap(const GuideScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final day in GuideCatalog.trainingDays) {
        expect(find.text(day.dayName.toUpperCase()), findsOneWidget);
      }
      expect(find.text('Complete Rest'), findsOneWidget);
      expect(find.text('Optional extras'), findsOneWidget);
      expect(find.text('Leg Press'), findsOneWidget);
      expect(find.text('Incline Smith Machine Press'), findsNothing);
    });

    testWidgets('exercise detail shows targets from the plan', (tester) async {
      await _setSize(tester, const Size(320, 640));
      await tester.pumpWidget(
        _wrap(const ExerciseGuideDetailScreen(
          exerciseName: 'Incline Dumbbell Press',
        )),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final plan = WorkoutSchedule.getWorkoutForWeekday(2)
          .exercises
          .firstWhere((e) => e.name == 'Incline Dumbbell Press');
      expect(find.text(plan.primaryMuscles.join(', ')), findsOneWidget);
      expect(find.text(plan.secondaryMuscles.join(', ')), findsOneWidget);
      expect(find.text(plan.targetDescription), findsOneWidget);
      expect(find.text('3 Sets × 6–10 Reps'), findsOneWidget);
      expect(find.text('HEAVY'), findsOneWidget);
      expect(find.text('Chest'), findsOneWidget);

      final map = tester.widget<MuscleMap>(find.byType(MuscleMap));
      expect(map.primary, {MuscleRegion.upperChest});
      expect(map.secondary, contains(MuscleRegion.anteriorDeltoid));

      for (final title in [
        'IN YOUR PLAN',
        'MUSCLE FOCUS',
        'HOW TO DO IT',
        'COMMON MISTAKES',
        'SAFETY & FORM',
      ]) {
        await tester.scrollUntilVisible(find.text(title), 200);
        expect(find.text(title), findsOneWidget);
      }
    });

    testWidgets('Deadlift detail shows the medical clearance note',
        (tester) async {
      await tester.pumpWidget(
        _wrap(const ExerciseGuideDetailScreen(exerciseName: 'Deadlift')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Technique-focused. Go heavy only after medical clearance.'),
        findsOneWidget,
      );
    });

    testWidgets('muscle group detail highlights the selected muscle',
        (tester) async {
      await _setSize(tester, const Size(320, 640));
      await tester.pumpWidget(
        _wrap(const MuscleGroupDetailScreen(groupId: MuscleGroupId.quadriceps)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Quadriceps — Front Thigh'), findsOneWidget);
      for (final name in [
        'Rectus Femoris',
        'Vastus Lateralis',
        'Vastus Medialis',
        'Vastus Intermedius',
      ]) {
        expect(find.text(name), findsOneWidget, reason: name);
      }

      MuscleMap map() => tester.widget<MuscleMap>(find.byType(MuscleMap));
      expect(map().primary, {
        MuscleRegion.rectusFemoris,
        MuscleRegion.vastusLateralis,
        MuscleRegion.vastusMedialis,
      });
      expect(map().markers.length, 3);

      await tester.ensureVisible(find.text('Vastus Lateralis'));
      await tester.tap(find.text('Vastus Lateralis'));
      await tester.pumpAndSettle();
      expect(map().primary, {MuscleRegion.vastusLateralis});
      expect(map().secondary, contains(MuscleRegion.rectusFemoris));

      await tester.scrollUntilVisible(find.text('Leg Extension'), 200);
      expect(find.text('Leg Extension'), findsOneWidget);
      expect(find.text('PRIMARY'), findsWidgets);
    });

    testWidgets('every muscle group page renders on a 320px phone',
        (tester) async {
      await _setSize(tester, const Size(320, 640));
      for (final group in MuscleAtlas.groups) {
        await tester.pumpWidget(_wrap(MuscleGroupDetailScreen(groupId: group.id)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: group.name);
        expect(find.text('${group.name} — ${group.location}'), findsOneWidget);
      }
    });

    testWidgets('every exercise page renders on a 320px phone',
        (tester) async {
      await _setSize(tester, const Size(320, 640));
      for (final exercise in GuideCatalog.exercises) {
        await tester.pumpWidget(
          _wrap(ExerciseGuideDetailScreen(exerciseName: exercise.name)),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: exercise.name);
      }
    });

    testWidgets('intensity guide explains each level and lists plan exercises',
        (tester) async {
      await _setSize(tester, const Size(320, 640));
      await tester.pumpWidget(_wrap(const IntensityGuideScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.textContaining('not universal physiological rules'),
          findsOneWidget);
      expect(find.text('HEAVY'), findsOneWidget);
      expect(find.text('5–8 reps'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('12–20 reps'), 200);
      expect(find.text('MODERATE'), findsOneWidget);
      expect(find.text('LIGHT'), findsOneWidget);
      expect(find.text('Barbell Back Squat'), findsOneWidget);
    });
  });
}
