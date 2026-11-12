import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/app.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/features/settings/presentation/screens/settings_screen.dart';

void main() {
  setUp(() {
    ThemeNotifier.instance.reset();
  });

  tearDown(() {
    ThemeNotifier.instance.reset();
  });

  group('SettingsScreen & Theme Toggle Tests', () {
    testWidgets('1. Settings screen shows the Black & White option', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Black & White'), findsOneWidget);
      expect(find.text('Use grayscale colors'), findsOneWidget);
      expect(find.text('App Information'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.byType(SwitchListTile), findsOneWidget);
    });

    testWidgets('2. Toggle can be changed', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(ThemeNotifier.instance.isBlackAndWhite, isFalse);
      expect(find.text('Light'), findsOneWidget);

      // Tap toggle
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      expect(ThemeNotifier.instance.isBlackAndWhite, isTrue);
      expect(find.text('Grayscale'), findsOneWidget);

      // Tap again to toggle off
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      expect(ThemeNotifier.instance.isBlackAndWhite, isFalse);
      expect(find.text('Light'), findsOneWidget);
    });

    testWidgets('3. Theme changes globally when toggled', (WidgetTester tester) async {
      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();

      // Initially false -> clean Light theme with blue accent
      expect(ThemeNotifier.instance.isBlackAndWhite, isFalse);
      final initialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(initialApp.theme?.brightness, Brightness.light);

      // Navigate to settings tab
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      // Toggle Black & White ON
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      expect(ThemeNotifier.instance.isBlackAndWhite, isTrue);

      // Check MaterialApp theme updated to monochrome dark grayscale
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.theme?.brightness, Brightness.dark);
    });

    testWidgets('4. Existing navigation still works after toggling theme', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const WorkoutTrackerApp());
      await tester.pumpAndSettle();

      // Go to settings tab
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      // Toggle B&W theme
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      // Navigate to Today tab
      await tester.tap(find.byIcon(Icons.fitness_center_outlined));
      await tester.pumpAndSettle();
      expect(find.text("TODAY'S WORKOUT"), findsOneWidget);

      // Navigate to History tab
      await tester.tap(find.byIcon(Icons.calendar_month_outlined));
      await tester.pumpAndSettle();
      expect(find.text('History'), findsWidgets);

      // Navigate to Progress tab
      await tester.tap(find.byIcon(Icons.trending_up_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Progress'), findsWidgets);
    });
  });
}
