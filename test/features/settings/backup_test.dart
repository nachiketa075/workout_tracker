import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workout_tracker/core/database/app_database.dart';
import 'package:workout_tracker/core/persistence/app_snapshot.dart';
import 'package:workout_tracker/core/persistence/backup_codec.dart';
import 'package:workout_tracker/core/persistence/persistence_service.dart';
import 'package:workout_tracker/core/persistence/storage/app_storage.dart';
import 'package:workout_tracker/core/persistence/storage/drift_storage.dart';
import 'package:workout_tracker/core/persistence/storage/shared_prefs_storage.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/demo/data/demo_data_service.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/logging/domain/services/rest_timer.dart';
import 'package:workout_tracker/features/settings/presentation/screens/settings_screen.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';
import 'package:workout_tracker/features/workouts/domain/models/workout_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sessions = InMemoryWorkoutSessionRepository.instance;
  final achievements = InMemoryAchievementRepository.instance;
  final bodyweights = InMemoryBodyweightRepository.instance;
  final service = PersistenceService.instance;
  final today = DateTime(2026, 11, 15);

  void clearMemory() {
    sessions.clear();
    achievements.clear();
    bodyweights.clear();
    InMemoryLogRepository.instance.clear();
    ThemeNotifier.instance.reset();
    RestTimer.instance.resetForTest();
  }

  late Directory tempDir;
  late File dbFile;

  Future<DriftStorage> openSqlite() async {
    final storage = DriftStorage(
      AppDatabase(NativeDatabase(dbFile)),
      backupDirectory: () async => Directory('${tempDir.path}/backups'),
    );
    await storage.open();
    return storage;
  }

  Future<void> relaunch() async {
    await service.shutdownForTest();
    clearMemory();
    await service.init(storage: await openSqlite());
  }

  setUp(() async {
    await service.shutdownForTest();
    clearMemory();
    tempDir = await Directory.systemTemp.createTemp('backup_test');
    dbFile = File('${tempDir.path}/workout_tracker.sqlite');
    await service.init(storage: await openSqlite());
  });
  tearDown(() async {
    await service.shutdownForTest();
    clearMemory();
    await tempDir.delete(recursive: true);
  });

  String sessionsJson() =>
      jsonEncode([for (final s in sessions.getAllSessions()) s.toJson()]);

  group('Backup format', () {
    test('exports versioned metadata, counts and the workout plan', () {
      DemoDataService.instance.loadSampleData(today: today);
      final data = jsonDecode(service.exportBackup(now: DateTime(2026, 11, 16)))
          as Map<String, dynamic>;

      expect(data['app'], 'workout_tracker');
      expect(data['formatVersion'], BackupCodec.formatVersion);
      expect(data['schemaVersion'], AppDatabase.currentSchemaVersion);
      expect(data['exportedAt'], startsWith('2026-11-16'));
      expect(data['appVersion'], isA<String>());
      expect(data['platform'], isA<String>());
      expect(data['counts'], {
        'sessions': DemoDataService.defaultSessionCount,
        'sets': AppSnapshot.capture().sessionSetCount,
        'personalRecords': achievements.getAllAchievements().length,
        'bodyweights': DemoDataService.defaultDays,
        'draftSets': 0,
      });
      expect(data['plan'], hasLength(7));
      expect(data['preferences'], isA<Map<String, dynamic>>());
    });

    test('export then import restores everything', () async {
      DemoDataService.instance.loadSampleData(today: today);
      ThemeNotifier.instance.setBlackAndWhite(true);
      final before = sessionsJson();
      final prsBefore = jsonEncode(
          [for (final a in achievements.getAllAchievements()) a.toJson()]);
      final backup = service.exportBackup();

      DemoDataService.instance.clearAllData();
      ThemeNotifier.instance.setBlackAndWhite(false);

      final summary = await service.importBackup(backup);
      expect(summary.workouts, DemoDataService.defaultSessionCount);
      expect(sessionsJson(), before);
      expect(
        jsonEncode(
            [for (final a in achievements.getAllAchievements()) a.toJson()]),
        prsBefore,
      );
      expect(ThemeNotifier.instance.isBlackAndWhite, isTrue);

      // And it survives a restart.
      await relaunch();
      expect(sessionsJson(), before);
    });

    test('restores backups made by earlier app versions', () async {
      final session = WorkoutSession(
        id: 'old-1',
        date: DateTime(2026, 10, 1),
        weekday: 4,
        workoutName: 'Legs',
        exerciseSets: const {},
      );
      final legacy = jsonEncode({
        'app': 'workout_tracker',
        'exportedAt': '2026-10-02T10:00:00.000',
        'version': 1,
        'blackAndWhite': false,
        'sessions': [session.toJson()],
        'achievements': [],
        'bodyweights': [
          {'date': '2026-10-01T00:00:00.000', 'weightKg': 72.0},
        ],
        'logs': {},
      });

      final preview = await service.previewBackup(legacy);
      expect(preview.metadata.formatVersion, 1);
      await service.importBackup(legacy);
      expect(sessions.getAllSessions().single.id, 'old-1');
      expect(bodyweights.getWeightForDate(DateTime(2026, 10, 1)), 72.0);
    });

    test('rejects text that is not a backup and keeps current data', () async {
      DemoDataService.instance.loadSampleData(today: today);
      final before = sessionsJson();

      for (final text in ['hello', '{"app": "other", "sessions": []}', '[]']) {
        await expectLater(
          service.importBackup(text),
          throwsA(isA<FormatException>()),
          reason: text,
        );
      }
      expect(sessionsJson(), before);
    });

    test('a damaged or edited backup changes nothing', () async {
      DemoDataService.instance.loadSampleData(today: today);
      final backup = jsonDecode(service.exportBackup()) as Map<String, dynamic>;
      final before = sessionsJson();

      // A broken record.
      final broken = Map<String, dynamic>.from(backup)
        ..['sessions'] = [
          {'id': 'x'},
        ];
      // Records removed, so the stored counts no longer match.
      final truncated = Map<String, dynamic>.from(backup)
        ..['sessions'] = (backup['sessions'] as List).take(3).toList();

      for (final damaged in [broken, truncated]) {
        await expectLater(
          service.importBackup(jsonEncode(damaged)),
          throwsA(isA<FormatException>()
              .having((e) => e.message, 'message', contains('damaged'))),
        );
      }
      expect(sessionsJson(), before);
    });

    test('a backup from a newer app version is refused', () async {
      final backup = jsonDecode(service.exportBackup()) as Map<String, dynamic>
        ..['formatVersion'] = BackupCodec.formatVersion + 1;
      await expectLater(
        service.importBackup(jsonEncode(backup)),
        throwsA(isA<FormatException>()
            .having((e) => e.message, 'message', contains('newer version'))),
      );
    });
  });

  group('Restore modes', () {
    test('replace keeps a safety copy of the previous data first', () async {
      DemoDataService.instance.loadSampleData(today: today);
      final previous = sessionsJson();
      final other = jsonEncode({
        'app': 'workout_tracker',
        'sessions': [],
        'achievements': [],
        'bodyweights': [],
        'logs': {},
      });

      final summary = await service.importBackup(other);
      expect(sessions.getAllSessions(), isEmpty);
      expect(summary.safetyBackup, isNotNull);

      final safety = File(summary.safetyBackup!);
      expect(safety.existsSync(), isTrue);
      final kept = BackupCodec.decode(safety.readAsStringSync());
      expect(
        jsonEncode([for (final s in kept.snapshot.sessions) s.toJson()]),
        previous,
      );
    });

    test('merge adds only new records, keeps existing ones and is repeatable',
        () async {
      DemoDataService.instance.loadSampleData(today: today);
      final backup = service.exportBackup();
      final all = sessions.getAllSessions();

      // Keep half the workouts, and change one that is also in the backup.
      DemoDataService.instance.clearAllData();
      for (final s in all.take(all.length ~/ 2)) {
        sessions.saveSession(s);
      }
      final edited = WorkoutSession(
        id: all.first.id,
        date: all.first.date,
        weekday: all.first.weekday,
        workoutName: all.first.workoutName,
        exerciseSets: const {},
      );
      sessions.saveSession(edited);
      await service.saveNow();

      final summary =
          await service.importBackup(backup, mode: RestoreMode.merge);
      expect(summary.workoutsAdded, all.length - all.length ~/ 2);
      expect(sessions.getAllSessions(), hasLength(all.length));
      expect(
        sessions.getSessionById(edited.id)!.exerciseSets,
        isEmpty,
        reason: 'the existing version is kept, never overwritten',
      );

      // Merging the same backup again adds nothing.
      final again = await service.importBackup(backup, mode: RestoreMode.merge);
      expect(again.workoutsAdded, 0);
      expect(sessions.getAllSessions(), hasLength(all.length));

      await relaunch();
      expect(sessions.getAllSessions(), hasLength(all.length));
    });

    test('preview warns about backups restored before or already in the app',
        () async {
      DemoDataService.instance.loadSampleData(today: today);
      final backup = service.exportBackup();

      var preview = await service.previewBackup(backup);
      expect(preview.matchesCurrentData, isTrue);
      expect(preview.alreadyImportedAt, isNull);
      expect(preview.counts['sessions'], DemoDataService.defaultSessionCount);

      await service.importBackup(backup, mode: RestoreMode.merge);
      preview = await service.previewBackup(backup);
      expect(preview.alreadyImportedAt, isNotNull);
    });

    test('if a restore cannot be saved, the previous data is kept', () async {
      await service.shutdownForTest();
      clearMemory();
      final storage = _FailingAfterLoadStorage();
      await service.init(storage: storage);
      sessions.saveSession(WorkoutSession(
        id: 'keep-me',
        date: DateTime(2026, 11, 1),
        weekday: 7,
        workoutName: 'Complete Rest',
        exerciseSets: const {},
      ));
      final backup = jsonEncode({
        'app': 'workout_tracker',
        'sessions': [],
        'achievements': [],
        'bodyweights': [],
        'logs': {},
      });

      storage.failSaves = true;
      await expectLater(
        service.importBackup(backup, mode: RestoreMode.merge),
        throwsA(isA<StorageException>()),
      );
      expect(sessions.getSessionById('keep-me'), isNotNull);
    });

    test('browser storage keeps safety copies too', () async {
      await service.shutdownForTest();
      clearMemory();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await service.init(storage: SharedPrefsStorage(prefs));
      DemoDataService.instance.loadSampleData(today: today);
      await service.importBackup(jsonEncode({
        'app': 'workout_tracker',
        'sessions': [],
        'achievements': [],
        'bodyweights': [],
        'logs': {},
      }));
      expect(prefs.getStringList('workout_tracker_safety_backups'), hasLength(1));
    });
  });

  group('Backup card', () {
    String? clipboard;
    late _FakeFilePicker picker;

    setUp(() async {
      // UI tests use in-memory storage: widget tests run on a fake clock, and
      // the SQLite save/restore paths are covered by the tests above.
      await service.shutdownForTest();
      clearMemory();
      await service.init(storage: _MemoryStorage());
      clipboard = null;
      picker = _FakeFilePicker();
      FilePickerPlatform.instance = picker;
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

    Future<void> tap(WidgetTester tester, String label) async {
      final finder = find.text(label);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('explains where data is stored', (tester) async {
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      expect(find.textContaining('saved permanently on this phone'),
          findsOneWidget);
      expect(find.textContaining('Uninstalling the app or clearing its storage'),
          findsOneWidget);
    });

    testWidgets('Save backup file writes the backup through the system picker',
        (tester) async {
      DemoDataService.instance.loadSampleData(today: today);
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      await tap(tester, 'Save backup file');

      expect(picker.savedName, startsWith('workout-tracker-backup-'));
      expect(picker.savedName, endsWith('.json'));
      final saved = BackupCodec.decode(utf8.decode(picker.savedBytes!));
      expect(saved.snapshot.sessions, hasLength(DemoDataService.defaultSessionCount));
      expect(find.textContaining('Backup saved'), findsOneWidget);
    });

    testWidgets('Copy backup as text puts all data on the clipboard',
        (tester) async {
      DemoDataService.instance.loadSampleData(today: today);
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      await tap(tester, 'Copy backup as text');

      final data = jsonDecode(clipboard!) as Map<String, dynamic>;
      expect(data['app'], 'workout_tracker');
      expect((data['sessions'] as List).length,
          DemoDataService.defaultSessionCount);
      expect(find.textContaining('Backup copied'), findsOneWidget);
    });

    testWidgets('restoring a backup file asks first, then replaces data',
        (tester) async {
      DemoDataService.instance.loadSampleData(today: today);
      picker.pickedText = service.exportBackup();
      DemoDataService.instance.clearAllData();

      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      await tap(tester, 'Restore from backup');
      await tap(tester, 'Choose backup file');

      expect(find.text('Restore this backup?'), findsOneWidget);
      expect(
        find.textContaining('${DemoDataService.defaultSessionCount} workouts'),
        findsOneWidget,
      );
      await tester.tap(find.text('Replace'));
      await tester.pumpAndSettle();

      expect(sessions.getAllSessions(),
          hasLength(DemoDataService.defaultSessionCount));
      expect(
        find.textContaining(
            'Restored ${DemoDataService.defaultSessionCount} workouts'),
        findsOneWidget,
      );
    });

    testWidgets('pasted backups can be merged', (tester) async {
      DemoDataService.instance.loadSampleData(today: today);
      clipboard = service.exportBackup();

      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      await tap(tester, 'Restore from backup');
      await tap(tester, 'Paste backup text');
      await tap(tester, 'Paste from clipboard');
      await tap(tester, 'Continue');

      expect(find.textContaining('exactly the data already in the app'),
          findsOneWidget);
      await tester.tap(find.text('Merge'));
      await tester.pumpAndSettle();

      expect(sessions.getAllSessions(),
          hasLength(DemoDataService.defaultSessionCount));
      expect(find.textContaining('0 new workouts added'), findsOneWidget);
    });

    testWidgets('restoring invalid text shows an error and keeps data',
        (tester) async {
      DemoDataService.instance.loadSampleData(today: today);
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      await tap(tester, 'Restore from backup');
      await tap(tester, 'Paste backup text');

      await tester.enterText(
        find.byKey(const ValueKey('restore-backup-field')),
        'not a backup',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Restore this backup?'), findsNothing);
      expect(sessions.getAllSessions(),
          hasLength(DemoDataService.defaultSessionCount));
      expect(find.textContaining('Nothing changed'), findsOneWidget);
    });
  });
}

/// In-memory storage that reports itself as the on-device database.
class _MemoryStorage implements AppStorage {
  AppSnapshot _saved = AppSnapshot.empty;
  final Map<String, String> _meta = {};
  final List<String> safetyBackups = [];

  @override
  String get kind => 'sqlite';

  @override
  int? get schemaVersion => AppDatabase.currentSchemaVersion;

  @override
  Future<AppSnapshot> load() async => _saved;

  @override
  Future<void> save(AppSnapshot snapshot) async => _saved = snapshot;

  @override
  Future<String?> readMeta(String key) async => _meta[key];

  @override
  Future<void> writeMeta(String key, String value) async => _meta[key] = value;

  @override
  Future<String> keepSafetyBackup(String backupJson) async {
    safetyBackups.add(backupJson);
    return 'memory';
  }

  @override
  Future<void> close() async {}
}

/// Storage that loads nothing and can be told to fail every save.
class _FailingAfterLoadStorage implements AppStorage {
  bool failSaves = false;

  @override
  String get kind => 'test';

  @override
  int? get schemaVersion => null;

  @override
  Future<AppSnapshot> load() async => AppSnapshot.empty;

  @override
  Future<void> save(AppSnapshot snapshot) async {
    if (failSaves) throw const StorageException('disk full');
  }

  @override
  Future<String?> readMeta(String key) async => null;

  @override
  Future<void> writeMeta(String key, String value) async {}

  @override
  Future<String> keepSafetyBackup(String backupJson) async => 'memory';

  @override
  Future<void> close() async {}
}

/// Stands in for the system file dialogs.
class _FakeFilePicker extends FilePickerPlatform {
  String? savedName;
  Uint8List? savedBytes;
  String? pickedText;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    savedName = fileName;
    savedBytes = bytes;
    return Uri.parse('content://downloads/$fileName');
  }

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    final text = pickedText;
    if (text == null) return const [];
    return [_MemoryFile('backup.json', utf8.encode(text))];
  }
}

final class _MemoryFile extends PlatformFile {
  _MemoryFile(this.name, this.bytes);

  @override
  final String name;
  final Uint8List bytes;

  @override
  Uri get uri => Uri.parse('memory://$name');

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}
