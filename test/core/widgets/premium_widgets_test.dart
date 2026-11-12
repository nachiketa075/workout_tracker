import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/theme/app_colors.dart';
import 'package:workout_tracker/core/theme/app_theme.dart';
import 'package:workout_tracker/core/theme/theme_notifier.dart';
import 'package:workout_tracker/core/widgets/metric_card.dart';
import 'package:workout_tracker/core/widgets/premium_button.dart';
import 'package:workout_tracker/core/widgets/premium_card.dart';
import 'package:workout_tracker/core/widgets/section_header.dart';
import 'package:workout_tracker/core/widgets/status_chip.dart';

void main() {
  tearDown(() {
    ThemeNotifier.instance.setBlackAndWhite(false);
  });

  group('Reusable Premium UI Widgets', () {
    testWidgets('PremiumCard renders child and responds to tap', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: Scaffold(
            body: PremiumCard(
              onTap: () => tapped = true,
              child: const Text('Card Content'),
            ),
          ),
        ),
      );

      expect(find.text('Card Content'), findsOneWidget);
      await tester.tap(find.text('Card Content'));
      expect(tapped, isTrue);
    });

    testWidgets('SectionHeader renders title and trailingText', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: const Scaffold(
            body: SectionHeader(
              title: 'WORKOUT EXERCISES',
              trailingText: 'Tap to log sets',
            ),
          ),
        ),
      );

      expect(find.text('WORKOUT EXERCISES'), findsOneWidget);
      expect(find.text('Tap to log sets'), findsOneWidget);
    });

    testWidgets('StatusChip renders label and optional icon', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: const Scaffold(
            body: StatusChip(
              label: '3 sets logged',
              icon: Icons.check_circle_rounded,
            ),
          ),
        ),
      );

      expect(find.text('3 sets logged'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });

    testWidgets('MetricCard renders overline, label, subtitle, and trailing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: const Scaffold(
            body: MetricCard(
              icon: Icons.monitor_weight_outlined,
              overline: 'DAILY CHECK-IN',
              label: 'Bodyweight',
              subtitle: 'Current body weight',
              trailing: Text('61.5 kg'),
            ),
          ),
        ),
      );

      expect(find.text('DAILY CHECK-IN'), findsOneWidget);
      expect(find.text('Bodyweight'), findsOneWidget);
      expect(find.text('Current body weight'), findsOneWidget);
      expect(find.text('61.5 kg'), findsOneWidget);
      expect(find.byIcon(Icons.monitor_weight_outlined), findsOneWidget);
    });

    testWidgets('PremiumButton variants render and handle taps across themes', (
      tester,
    ) async {
      var pressedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.currentTheme,
          home: Scaffold(
            body: Column(
              children: [
                PremiumButton(
                  label: 'Add Set',
                  icon: Icons.add_rounded,
                  onPressed: () => pressedCount++,
                ),
                PremiumButton(
                  label: 'Secondary Action',
                  variant: PremiumButtonVariant.secondary,
                  onPressed: () => pressedCount++,
                ),
                const PremiumButton(
                  label: 'Workout Completed ✓',
                  variant: PremiumButtonVariant.completed,
                  onPressed: null,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Add Set'), findsOneWidget);
      expect(find.text('Secondary Action'), findsOneWidget);
      expect(find.text('Workout Completed ✓'), findsOneWidget);

      await tester.tap(find.text('Add Set'));
      await tester.tap(find.text('Secondary Action'));
      expect(pressedCount, 2);

      ThemeNotifier.instance.setBlackAndWhite(true);
      expect(AppColors.onPrimary, isNot(equals(Colors.white)));
    });
  });
}
