import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/settings/presentation/screens/settings_screen.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sessions = InMemoryWorkoutSessionRepository.instance;
  final achievements = InMemoryAchievementRepository.instance;
  final bodyweights = InMemoryBodyweightRepository.instance;
  final service = PersistenceService.instance;
  final today = DateTime(2026, 11, 15);

  void clearAll() {
    service.detach();
    sessions.clear();
    achievements.clear();
    bodyweights.clear();
    InMemoryLogRepository.instance.clear();
    ThemeNotifier.instance.reset();
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    clearAll();
  });
  tearDown(clearAll);

  String sessionsJson() =>
      jsonEncode([for (final s in sessions.getAllSessions()) s.toJson()]);

  group('PersistenceService backup', () {
    test('export then import restores everything', () async {
      await service.init();
      DemoDataService.instance.loadSampleData(today: today);
      ThemeNotifier.instance.setBlackAndWhite(true);
      final before = sessionsJson();
      final prCount = achievements.getAllAchievements().length;

      final backup = service.exportBackup(now: today);
      expect(jsonDecode(backup)['app'], 'workout_tracker');

      DemoDataService.instance.clearAllData();
      ThemeNotifier.instance.reset();
      expect(sessions.getAllSessions(), isEmpty);

      final summary = await service.importBackup(backup);
      expect(summary.workouts, sessions.getAllSessions().length);
      expect(summary.records, prCount);
      expect(summary.bodyweights, bodyweights.getAllEntries().length);
      expect(sessionsJson(), before);
      expect(ThemeNotifier.instance.isBlackAndWhite, isTrue);

      // The restored data is saved for the next launch too.
      clearAll();
      await service.init();
      expect(sessionsJson(), before);
    });

    test('rejects text that is not a backup and keeps current data',
        () async {
      DemoDataService.instance.loadSampleData(today: today);
      final before = sessionsJson();

      for (final bad in ['hello', '{"foo": 1}', '[]', '']) {
        await expectLater(
          service.importBackup(bad),
          throwsA(isA<FormatException>()),
          reason: bad,
        );
      }
      expect(sessionsJson(), before);
    });

    test('a damaged backup changes nothing', () async {
      DemoDataService.instance.loadSampleData(today: today);
      final before = sessionsJson();
      final backup =
          jsonDecode(service.exportBackup()) as Map<String, dynamic>;
      // Corrupt one set deep inside the last session.
      final lastSession = (backup['sessions'] as List).last as Map;
      final sets = (lastSession['exerciseSets'] as Map).values.first as List;
      (sets.first as Map)['reps'] = 'lots';

      await expectLater(
        service.importBackup(jsonEncode(backup)),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('damaged'),
          ),
        ),
      );
      expect(sessionsJson(), before);
    });
  });

  group('Backup card', () {
    String? clipboard;

    setUp(() {
      clipboard = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String?;
          return null;
        }
        if (call.method == 'Clipboard.getData') {
          return {'text': clipboard};
        }
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    Widget subject() => MaterialApp(
          theme: AppTheme.currentTheme,
          home: const SettingsScreen(),
        );

    Future<void> tapButton(WidgetTester tester, String label) async {
      final finder = find.text(label);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('Copy backup puts all data on the clipboard', (tester) async {
      DemoDataService.instance.loadSampleData(today: today);
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      await tapButton(tester, 'Copy backup');

      expect(clipboard, isNotNull);
      final data = jsonDecode(clipboard!) as Map<String, dynamic>;
      expect(data['app'], 'workout_tracker');
      expect((data['sessions'] as List).length, DemoDataService.defaultDays);
      expect(find.textContaining('Backup copied'), findsOneWidget);
    });

    testWidgets('Restore pastes the clipboard and replaces data',
        (tester) async {
      DemoDataService.instance.loadSampleData(today: today);
      clipboard = service.exportBackup();
      DemoDataService.instance.clearAllData();

      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      await tapButton(tester, 'Restore from backup');

      expect(find.text('Paste from clipboard'), findsOneWidget);
      await tester.tap(find.text('Paste from clipboard'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();

      expect(sessions.getAllSessions(), hasLength(DemoDataService.defaultDays));
      expect(find.textContaining('Restored ${DemoDataService.defaultDays} workouts'), findsOneWidget);
    });

    testWidgets('Restoring invalid text shows an error and keeps data',
        (tester) async {
      DemoDataService.instance.loadSampleData(today: today);
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      await tapButton(tester, 'Restore from backup');

      await tester.enterText(
        find.byKey(const ValueKey('restore-backup-field')),
        'not a backup',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();

      expect(sessions.getAllSessions(), hasLength(DemoDataService.defaultDays));
      expect(find.textContaining('Nothing changed'), findsOneWidget);
    });
  });
}
