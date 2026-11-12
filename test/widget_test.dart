import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/app.dart';
import 'package:workout_tracker/features/workouts/data/workout_schedule.dart';

void main() {
  testWidgets('Workout Tracker smoke test - navigates across 4 tabs with Today workout', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WorkoutTrackerApp());
    await tester.pumpAndSettle();

    final expectedTodayWorkout = WorkoutSchedule.getWorkoutForDate(DateTime.now());

    // Initially on Today tab - verifies today's workout title is rendered
    expect(find.text(expectedTodayWorkout.title), findsOneWidget);
    expect(find.text('Bodyweight'), findsOneWidget);

    // Tap History tab
    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsWidgets);
    expect(find.text('No completed workouts recorded yet.'), findsOneWidget);

    // Tap Progress tab
    await tester.tap(find.byIcon(Icons.trending_up_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Progress'), findsWidgets);
    expect(find.text('Progress analytics will appear here.'), findsOneWidget);

    // Tap Settings tab
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('App preferences and configurations.'), findsOneWidget);
  });
}
