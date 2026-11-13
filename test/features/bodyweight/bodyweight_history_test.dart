import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/app.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/features/achievements/data/in_memory_achievement_repository.dart';
import 'package:workout_tracker/features/bodyweight/domain/bodyweight_stats.dart';
import 'package:workout_tracker/features/bodyweight/presentation/screens/bodyweight_history_screen.dart';
import 'package:workout_tracker/features/logging/data/in_memory_log_repository.dart';
import 'package:workout_tracker/features/today/data/in_memory_bodyweight_repository.dart';
import 'package:workout_tracker/features/today/domain/models/bodyweight_entry.dart';
import 'package:workout_tracker/features/workouts/data/in_memory_workout_session_repository.dart';

void main() {
  final repo = InMemoryBodyweightRepository.instance;
  final today = DateTime(2026, 11, 13);
  DateTime daysAgo(int d) => DateTime(today.year, today.month, today.day - d);

  void clearAll() {
    repo.clear();
    InMemoryWorkoutSessionRepository.instance.clear();
    InMemoryAchievementRepository.instance.clear();
    InMemoryLogRepository.instance.clear();
  }

  setUp(clearAll);
  tearDown(clearAll);

  group('BodyweightStats', () {
    final entries = [
      BodyweightEntry(date: daysAgo(40), weightKg: 74.0),
      BodyweightEntry(date: daysAgo(20), weightKg: 73.0),
      BodyweightEntry(date: daysAgo(6), weightKg: 72.4),
      BodyweightEntry(date: daysAgo(3), weightKg: 72.8),
      BodyweightEntry(date: daysAgo(0), weightKg: 72.0),
    ];

    test('filters entries to the selected range, oldest first', () {
      List<double> weights(BodyweightRange r) =>
          BodyweightStats.forRange(entries.reversed.toList(), r, today: today)
              .entries
              .map((e) => e.weightKg)
              .toList();

      expect(weights(BodyweightRange.week), [72.4, 72.8, 72.0]);
      expect(weights(BodyweightRange.month), [73.0, 72.4, 72.8, 72.0]);
      expect(weights(BodyweightRange.all), hasLength(5));
    });

    test('7D includes exactly the last 7 calendar days', () {
      final stats = BodyweightStats.forRange(
        [
          BodyweightEntry(date: daysAgo(7), weightKg: 70),
          BodyweightEntry(date: daysAgo(6), weightKg: 71),
        ],
        BodyweightRange.week,
        today: today,
      );
      expect(stats.entries.single.weightKg, 71);
    });

    test('computes change, lowest, highest and average', () {
      final stats =
          BodyweightStats.forRange(entries, BodyweightRange.month, today: today);
      expect(stats.change, -1.0);
      expect(stats.lowest, 72.0);
      expect(stats.highest, 73.0);
      expect(stats.average, 72.6);
      expect(stats.changeAt(0), isNull);
      expect(stats.changeAt(2), 0.4);
    });

    test('single entry has no change', () {
      final stats = BodyweightStats.forRange(
        [BodyweightEntry(date: today, weightKg: 70)],
        BodyweightRange.all,
      );
      expect(stats.change, isNull);
      expect(stats.average, 70);
    });

    test('formats values', () {
      expect(BodyweightStats.formatChange(-1.24), '−1.2 kg');
      expect(BodyweightStats.formatChange(0.4), '+0.4 kg');
      expect(BodyweightStats.formatChange(0.01), '0.0 kg');
      expect(BodyweightStats.formatChange(null), '—');
      expect(BodyweightStats.formatKg(72), '72.0 kg');
      expect(BodyweightStats.formatKg(71.56), '71.6 kg');
    });
  });

  group('BodyweightHistoryScreen', () {
    Widget subject() => MaterialApp(
          theme: AppTheme.currentTheme,
          home: BodyweightHistoryScreen(today: today),
        );

    void seed() {
      repo.setBodyweight(daysAgo(40), 74.0);
      repo.setBodyweight(daysAgo(20), 73.0);
      repo.setBodyweight(daysAgo(6), 72.4);
      repo.setBodyweight(daysAgo(3), 72.8);
      repo.setBodyweight(daysAgo(0), 72.0);
    }

    testWidgets('shows an empty state with no entries', (tester) async {
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      expect(find.text('No bodyweight logged yet'), findsOneWidget);
    });

    testWidgets('shows current weight, change and check-ins', (tester) async {
      seed();
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      expect(find.text('72.0 kg'), findsNWidgets(2)); // current + latest row
      expect(find.text('−1.0 kg'), findsOneWidget); // 30D change
      expect(find.text('4 entries'), findsOneWidget);
      expect(find.text('Fri · Nov 13'), findsOneWidget);
      expect(find.text('Sun · Oct 4'), findsNothing); // outside 30D
    });

    testWidgets('switching range updates stats and list', (tester) async {
      seed();
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      await tester.tap(find.text('7D'));
      await tester.pumpAndSettle();
      expect(find.text('3 entries'), findsOneWidget);
      expect(find.text('−0.4 kg'), findsWidgets);

      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.text('5 entries'), findsOneWidget);
      expect(find.text('−2.0 kg'), findsOneWidget);
    });

    testWidgets('swipe deletes a check-in and Undo restores it',
        (tester) async {
      seed();
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();

      final row = find.text('Tue · Nov 10');
      await tester.ensureVisible(row);
      await tester.drag(row, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(repo.getWeightForDate(daysAgo(3)), isNull);
      expect(find.text('3 entries'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(repo.getWeightForDate(daysAgo(3)), 72.8);
      expect(find.text('4 entries'), findsOneWidget);
    });
  });

  group('Entry points', () {
    testWidgets('Today bodyweight card opens the history', (tester) async {
      repo.setBodyweight(DateTime.now(), 71.5);
      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('View history'));
      await tester.pumpAndSettle();
      expect(find.byType(BodyweightHistoryScreen), findsOneWidget);
      expect(find.text('71.5 kg'), findsWidgets);
    });

    testWidgets('Progress tab shows latest weight and opens the history',
        (tester) async {
      repo.setBodyweight(DateTime.now(), 71.5);
      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.trending_up_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Bodyweight'), findsWidgets);
      expect(find.text('71.5 kg'), findsOneWidget);
      await tester.tap(find.text('71.5 kg'));
      await tester.pumpAndSettle();
      expect(find.byType(BodyweightHistoryScreen), findsOneWidget);
    });
  });
}
