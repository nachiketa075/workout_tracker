import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workout_tracker/core/database/app_database.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/persistence/storage/drift_storage.dart';
import 'package:workout_tracker/core/persistence/storage/shared_prefs_storage.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/achievements/domain/services/personal_record_service.dart';
import 'package:workout_tracker/features/history/presentation/screens/history_session_detail_screen.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/models/drop_stage.dart';
import 'package:workout_tracker/features/logging/domain/models/exercise_equipment.dart';
import 'package:workout_tracker/features/logging/domain/models/workout_set.dart';
import 'package:workout_tracker/features/logging/domain/services/equipment_preferences.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/logging/presentation/screens/exercise_logging_screen.dart';
import 'package:workout_tracker/features/settings/presentation/widgets/bar_weight_card.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/today/presentation/screens/today_screen.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/exercise.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';
import 'package:workout_tracker/features/workouts/domain/services/session_editor.dart';
import 'package:workout_tracker/features/today/domain/today_active_day.dart';

const _preacherCurl = Exercise(name: 'Preacher Curl', targetMuscle: 'Biceps');
const _barbellCurl = Exercise(name: 'Barbell Curl', targetMuscle: 'Biceps');
const _deadlift = Exercise(name: 'Deadlift', targetMuscle: 'Back');
const _pushdown = Exercise(name: 'Triceps Pushdown', targetMuscle: 'Triceps');

const _normal = WorkoutSet(
  id: 'n1',
  weightKg: 25,
  reps: 10,
  easyReps: 4,
  mediumReps: 4,
  hardReps: 2,
);

/// The drop set from the spec: 30 × 10, then 25 × 8, then 20 × 6.
const _dropSet = WorkoutSet(
  id: 'd1',
  weightKg: 30,
  reps: 10,
  easyReps: 3,
  mediumReps: 5,
  hardReps: 2,
  isDropSet: true,
  drops: [DropStage(weightKg: 25, reps: 8), DropStage(weightKg: 20, reps: 6)],
);

const _barbellSet = WorkoutSet(
  id: 'bb1',
  weightKg: 60,
  reps: 8,
  easyReps: 2,
  mediumReps: 4,
  hardReps: 2,
  equipment: ExerciseEquipment.barbell,
  rodWeightKg: 20,
);

WorkoutSession _session(
  String id,
  DateTime date,
  Map<String, List<WorkoutSet>> sets,
) => WorkoutSession(
  id: id,
  date: date,
  weekday: date.weekday,
  workoutName: 'Biceps + Triceps',
  exerciseSets: sets,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final logs = InMemoryLogRepository.instance;
  final sessions = InMemoryWorkoutSessionRepository.instance;
  final records = InMemoryAchievementRepository.instance;
  final prefs = EquipmentPreferences.instance;
  final service = PersistenceService.instance;

  void clearMemory() {
    logs.clear();
    sessions.clear();
    records.clear();
    InMemoryBodyweightRepository.instance.clear();
    ThemeNotifier.instance.reset();
    RestTimer.instance.resetForTest();
    prefs.resetForTest();
  }

  setUp(() async {
    TodayActiveDay.forget();
    await service.shutdownForTest();
    clearMemory();
  });
  tearDown(() async {
    await service.shutdownForTest();
    clearMemory();
  });

  group('Drop set model', () {
    test('a drop set is one logical set however many drops it has', () {
      final oneDrop = _dropSet.copyWith(
        id: 'd2',
        drops: const [DropStage(weightKg: 25, reps: 8)],
      );
      expect(
        _session('a', DateTime(2026, 11, 4), {
          'X': [_normal],
        }).totalSets,
        1,
      );
      expect(
        _session('b', DateTime(2026, 11, 4), {
          'X': [oneDrop],
        }).totalSets,
        1,
      );
      expect(
        _session('c', DateTime(2026, 11, 4), {
          'X': [_dropSet],
        }).totalSets,
        1,
      );
      // Normal + drop set (2 drops) + normal = 3 sets, not 5.
      final three = _session('d', DateTime(2026, 11, 4), {
        'X': [_normal, _dropSet, _normal.copyWith(id: 'n2')],
      });
      expect(three.totalSets, 3);
    });

    test('volume is the sum of all stages; records use the main stage', () {
      expect(_dropSet.volume, 30 * 10 + 25 * 8 + 20 * 6); // 620 kg
      expect(_dropSet.mainVolume, 300);
      expect(_normal.volume, _normal.mainVolume);
    });

    test('the full structure round-trips through JSON', () {
      for (final set in [_normal, _dropSet, _barbellSet]) {
        expect(WorkoutSet.fromJson(set.toJson()), set);
      }
      // Normal sets are written exactly as before.
      expect(_normal.toJson().keys, [
        'id',
        'weightKg',
        'reps',
        'easyReps',
        'mediumReps',
        'hardReps',
      ]);
      // Drop sets saved by the previous version (no drops list) still load.
      final old = WorkoutSet.fromJson({..._normal.toJson(), 'isDropSet': true});
      expect(old.isDropSet, isTrue);
      expect(old.drops, isEmpty);
    });

    test('drops never create personal records of their own', () {
      final prior = _session('prior', DateTime(2026, 11, 4), {
        'Deadlift': [
          const WorkoutSet(
            id: 'p',
            weightKg: 100,
            reps: 5,
            easyReps: 1,
            mediumReps: 2,
            hardReps: 2,
          ),
        ],
      });
      // Same main stage as before; the drop has more reps and volume.
      final today = _session('today', DateTime(2026, 11, 11), {
        'Deadlift': [
          const WorkoutSet(
            id: 't',
            weightKg: 100,
            reps: 5,
            easyReps: 1,
            mediumReps: 2,
            hardReps: 2,
            isDropSet: true,
            drops: [DropStage(weightKg: 80, reps: 10)],
          ),
        ],
      });
      expect(
        PersonalRecordService.instance.detectPRsForSession(
          completedSession: today,
          priorSessions: [prior],
        ),
        isEmpty,
      );
    });
  });

  group('SQLite persistence', () {
    late Directory dir;
    late File file;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('drop_set_test');
      file = File('${dir.path}/workout_tracker.sqlite');
    });
    tearDown(() => dir.delete(recursive: true));

    Future<void> launch() async {
      await service.shutdownForTest();
      clearMemory();
      final storage = DriftStorage(
        AppDatabase(NativeDatabase(file)),
        backupDirectory: () async => Directory('${dir.path}/backups'),
      );
      await storage.open();
      await service.init(storage: storage);
    }

    test('drop sets and bar weights survive a restart', () async {
      await launch();
      logs.addSet('Barbell Curl', _normal);
      logs.addSet('Barbell Curl', _dropSet);
      sessions.saveSession(
        _session('s1', DateTime(2026, 11, 4), {
          'Barbell Curl': [_normal, _dropSet],
          'Deadlift': [_barbellSet],
        }),
      );
      prefs.setDefaultBarWeight(20);
      prefs.setCustomBar('Preacher Curl', useCustom: true, weightKg: 15);
      await service.saveNow();

      await launch();
      expect(logs.getSetsForExercise('Barbell Curl'), [_normal, _dropSet]);
      final session = sessions.getSessionById('s1')!;
      expect(session.getSetsForExercise('Barbell Curl'), [_normal, _dropSet]);
      expect(session.getSetsForExercise('Deadlift'), [_barbellSet]);
      expect(prefs.defaultBarWeightKg, 20);
      expect(prefs.barWeightFor('Preacher Curl'), 15);
      expect(prefs.barWeightFor('Deadlift'), 20);
    });

    test(
      'editing keeps the structure; deleting removes the whole drop set',
      () async {
        await launch();
        logs.addSet('Barbell Curl', _normal);
        logs.addSet('Barbell Curl', _dropSet);
        await service.saveNow();

        final edited = _dropSet.copyWith(
          drops: const [
            DropStage(weightKg: 25, reps: 8),
            DropStage(weightKg: 20, reps: 7),
            DropStage(weightKg: 15, reps: 6),
          ],
        );
        logs.updateSet('Barbell Curl', edited);
        await service.saveNow();
        await launch();
        expect(logs.getSetsForExercise('Barbell Curl')[1], edited);

        logs.deleteSet('Barbell Curl', 'd1');
        await service.saveNow();
        await launch();
        expect(logs.getSetsForExercise('Barbell Curl'), [_normal]);
      },
    );
  });

  group('Backup', () {
    test('export → restore keeps drop sets and bar weights exactly', () async {
      SharedPreferences.setMockInitialValues({});
      await service.init(
        storage: SharedPrefsStorage(await SharedPreferences.getInstance()),
      );
      logs.addSet('Barbell Curl', _dropSet);
      sessions.saveSession(
        _session('s1', DateTime(2026, 11, 4), {
          'Barbell Curl': [_normal, _dropSet],
          'Deadlift': [_barbellSet],
        }),
      );
      prefs.setDefaultBarWeight(20);
      prefs.setCustomBar('Preacher Curl', useCustom: true, weightKg: 15);
      final backup = service.exportBackup();
      final before = jsonEncode(sessions.getSessionById('s1')!.toJson());

      void expectRestored() {
        expect(jsonEncode(sessions.getSessionById('s1')!.toJson()), before);
        expect(
          sessions.getSessionById('s1')!.getSetsForExercise('Barbell Curl')[1],
          _dropSet,
        );
        expect(logs.getSetsForExercise('Barbell Curl'), [_dropSet]);
        expect(prefs.defaultBarWeightKg, 20);
        expect(prefs.barWeightFor('Preacher Curl'), 15);
      }

      for (final mode in RestoreMode.values) {
        sessions.clear();
        logs.clear();
        prefs.resetForTest();
        await service.importBackup(backup, mode: mode);
        expectRestored();
      }
    });
  });

  group('Logging screen', () {
    Future<void> pumpScreen(WidgetTester tester, Exercise exercise) async {
      tester.view.physicalSize = const Size(400, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: ExerciseLoggingScreen(exercise: exercise),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester, String key, String text) async {
      await tester.enterText(find.byKey(ValueKey(key)), text);
      await tester.pump();
    }

    Future<void> fillMain(
      WidgetTester tester, {
      required String weight,
      String reps = '10',
    }) async {
      await enter(tester, 'weight_input', weight);
      await enter(tester, 'total_reps_input', reps);
      await enter(tester, 'easy_reps_input', '4');
      await enter(tester, 'medium_reps_input', '4');
      await enter(tester, 'hard_reps_input', '${int.parse(reps) - 8}');
    }

    Future<void> tapButton(WidgetTester tester, String label) async {
      final button = find.widgetWithText(ElevatedButton, label);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('a drop set with two drops is logged as ONE set', (
      tester,
    ) async {
      await pumpScreen(tester, _pushdown);

      await tapKey(tester, 'set_type_drop');
      expect(find.text('MAIN'), findsOneWidget);
      expect(find.text('Drop 1'), findsOneWidget);
      await fillMain(tester, weight: '30');
      await enter(tester, 'drop_weight_0', '25');
      await enter(tester, 'drop_reps_0', '8');
      await tapKey(tester, 'add_drop');
      await enter(tester, 'drop_weight_1', '20');
      await enter(tester, 'drop_reps_1', '6');
      await tapButton(tester, 'Add Drop Set');

      final sets = logs.getSetsForExercise('Triceps Pushdown');
      expect(sets, hasLength(1));
      expect(sets.single.isDropSet, isTrue);
      expect((sets.single.weightKg, sets.single.reps), (30.0, 10));
      expect(sets.single.drops, const [
        DropStage(weightKg: 25, reps: 8),
        DropStage(weightKg: 20, reps: 6),
      ]);
      expect(find.text('CURRENT SETS (1)'), findsOneWidget);
      expect(find.text('DROP SET'), findsOneWidget);
      expect(find.text('Drop set volume: 620 kg'), findsOneWidget);

      // Back to a normal set afterwards; normal + drop + normal = 3 sets.
      expect(find.text('MAIN'), findsNothing);
      await fillMain(tester, weight: '25');
      await tapButton(tester, 'Add Set');
      expect(find.text('CURRENT SETS (2)'), findsOneWidget);
    });

    testWidgets('a drop set needs valid drops', (tester) async {
      await pumpScreen(tester, _pushdown);
      await tapKey(tester, 'set_type_drop');
      await fillMain(tester, weight: '30');
      await tapButton(tester, 'Add Drop Set');
      expect(
        find.text('Drop 1: enter a weight (0 or greater).'),
        findsOneWidget,
      );
      expect(logs.getSetsForExercise('Triceps Pushdown'), isEmpty);
    });

    testWidgets('editing a drop set keeps its drops; deleting removes it all', (
      tester,
    ) async {
      logs.addSet('Triceps Pushdown', _dropSet);
      await pumpScreen(tester, _pushdown);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('edit_drop_weight_1')))
            .controller!
            .text,
        '20',
      );
      await enter(tester, 'edit_drop_reps_1', '7');
      final save = find.text('Save Changes');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      final edited = logs.getSetsForExercise('Triceps Pushdown').single;
      expect(edited.drops, const [
        DropStage(weightKg: 25, reps: 8),
        DropStage(weightKg: 20, reps: 7),
      ]);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(logs.getSetsForExercise('Triceps Pushdown'), isEmpty);
    });

    testWidgets('the default bar weight is used by every barbell exercise', (
      tester,
    ) async {
      prefs.setDefaultBarWeight(20);

      for (final exercise in [_deadlift, _barbellCurl]) {
        logs.clear();
        await tester.pumpWidget(const SizedBox());
        await pumpScreen(tester, exercise);
        expect(
          find.text('Default · 20 kg'),
          findsOneWidget,
          reason: exercise.name,
        );
        expect(find.text('Plates (kg)'), findsOneWidget);
        await fillMain(tester, weight: '40');
        expect(
          find.text('Rod 20 kg + Plates 40 kg = 60 kg total'),
          findsOneWidget,
        );
        await tapButton(tester, 'Add Set');
        final set = logs.getSetsForExercise(exercise.name).single;
        expect(
          (set.weightKg, set.rodWeightKg),
          (60.0, 20.0),
          reason: exercise.name,
        );
      }

      // Preacher Curl offers the same default once Barbell / Rod is chosen.
      await tester.pumpWidget(const SizedBox());
      await pumpScreen(tester, _preacherCurl);
      await tapKey(tester, 'equipment_barbell');
      expect(find.text('Default · 20 kg'), findsOneWidget);
    });

    testWidgets('a custom bar overrides the default for that exercise only', (
      tester,
    ) async {
      prefs.setDefaultBarWeight(20);
      await pumpScreen(tester, _preacherCurl);
      await tapKey(tester, 'equipment_barbell');
      await tapKey(tester, 'bar_custom');
      await enter(tester, 'custom_bar_input', '15');
      await fillMain(tester, weight: '10');
      expect(
        find.text('Rod 15 kg + Plates 10 kg = 25 kg total'),
        findsOneWidget,
      );
      await tapButton(tester, 'Add Set');

      final set = logs.getSetsForExercise('Preacher Curl').single;
      expect((set.weightKg, set.rodWeightKg), (25.0, 15.0));
      expect(prefs.defaultBarWeightKg, 20, reason: 'default unchanged');
      expect(prefs.barWeightFor('Preacher Curl'), 15);
      expect(prefs.barWeightFor('Barbell Curl'), 20);

      // Coming back keeps the custom bar for Preacher Curl only.
      await tester.pumpWidget(const SizedBox());
      await pumpScreen(tester, _preacherCurl);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('custom_bar_input')))
            .controller!
            .text,
        '15',
      );
      await tester.pumpWidget(const SizedBox());
      await pumpScreen(tester, _barbellCurl);
      expect(find.text('Default · 20 kg'), findsOneWidget);
    });

    testWidgets('the default bar can be set the first time from any exercise', (
      tester,
    ) async {
      await pumpScreen(tester, _deadlift);
      // Without a default, barbell exercises log the total as before.
      expect(find.text('Weight (kg)'), findsOneWidget);
      await tapKey(tester, 'equipment_barbell');
      await enter(tester, 'default_bar_input', '20');
      expect(prefs.defaultBarWeightKg, 20);
    });

    testWidgets('barbell drop sets add the bar to each drop', (tester) async {
      prefs.setDefaultBarWeight(20);
      await pumpScreen(tester, _barbellCurl);
      await tapKey(tester, 'set_type_drop');
      await fillMain(tester, weight: '20');
      await enter(tester, 'drop_weight_0', '10');
      await enter(tester, 'drop_reps_0', '8');
      await tapButton(tester, 'Add Drop Set');

      final set = logs.getSetsForExercise('Barbell Curl').single;
      expect(set.weightKg, 40);
      expect(set.drops.single, const DropStage(weightKg: 30, reps: 8));
    });

    testWidgets('Settings shows and saves the default bar weight', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: const Scaffold(body: BarWeightCard()),
        ),
      );
      await enter(tester, 'default_bar_weight_setting', '20');
      expect(prefs.defaultBarWeightKg, 20);
      await enter(tester, 'default_bar_weight_setting', '');
      expect(prefs.defaultBarWeightKg, isNull);
    });
  });

  group('History', () {
    testWidgets('a drop set shows as one set with its drops', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: HistorySessionDetailScreen(
            session: _session('s', DateTime(2026, 11, 4), {
              'Barbell Curl': [_normal, _dropSet],
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Set 2'), findsOneWidget);
      expect(find.text('Set 3'), findsNothing);
      expect(find.text('DROP SET'), findsOneWidget);
      expect(find.text('25 kg × 8'), findsOneWidget);
      expect(find.text('20 kg × 6'), findsOneWidget);
    });

    testWidgets(
      'a barbell exercise completed from Today keeps one history',
      (tester) async {
        prefs.setDefaultBarWeight(20);
        logs.addSet('Barbell Curl', _barbellSet);

        tester.view.physicalSize = const Size(400, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.currentTheme,
            home: TodayScreen(selectedDate: DateTime(2026, 11, 11)),
          ),
        );
        await tester.pumpAndSettle();
        final complete = find.widgetWithText(
          ElevatedButton,
          'Complete Workout',
        );
        await tester.ensureVisible(complete);
        await tester.tap(complete);
        await tester.pumpAndSettle();

        final today = sessions.getAllSessions().single;
        expect(today.exerciseSets.keys, ['Barbell Curl']);
        expect(
          today.exerciseSets.keys,
          isNot(contains('Barbell Curl — Barbell')),
        );
      },
    );

    test(
      'Preacher Curl history is kept per equipment when an old workout is '
      'edited',
      () {
        // Preacher Curl left the plan, but its history stays editable.
        final lastWeek = _session('last-week', DateTime(2026, 11, 4), {
          'Preacher Curl — Dumbbell': [
            const WorkoutSet(
              id: 'p1',
              weightKg: 12,
              reps: 10,
              easyReps: 4,
              mediumReps: 4,
              hardReps: 2,
              equipment: ExerciseEquipment.dumbbell,
            ),
          ],
        });
        final thisWeek = _session('this-week', DateTime(2026, 11, 11), {
          'Barbell Curl': [_barbellSet],
        });
        sessions.saveSession(lastWeek);
        sessions.saveSession(thisWeek);

        final editor = SessionEditor(thisWeek);
        editor.addSet(
          'Preacher Curl',
          _barbellSet.copyWith(id: 'pb', weightKg: 30, rodWeightKg: 15),
        );
        final edited = editor.buildSession();
        editor.dispose();
        sessions.saveSession(edited);
        PersonalRecordService.instance.recalculateFrom(
          from: lastWeek.date,
          sessionRepository: sessions,
          achievementRepository: records,
        );

        expect(
          sessions.getSessionById('this-week')!.exerciseSets.keys,
          unorderedEquals(['Barbell Curl', 'Preacher Curl — Barbell']),
        );
        expect(
          sessions.getSessionById('last-week')!.exerciseSets.keys,
          ['Preacher Curl — Dumbbell'],
        );
        expect(
          records.getAllAchievements().where((a) => a.type.name == 'weightPR'),
          isEmpty,
          reason: 'a 30 kg barbell set is never compared with 12 kg dumbbells',
        );
      },
    );
  });
}
