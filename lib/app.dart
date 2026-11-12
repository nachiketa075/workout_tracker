import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_notifier.dart';
import 'features/navigation/presentation/screens/main_navigation_screen.dart';

/// Root widget for the Workout Tracker application.
///
/// Listens to [ThemeNotifier] to rebuild the entire widget tree when the
/// Black & White theme toggle changes, applying the new palette globally.
class WorkoutTrackerApp extends StatelessWidget {
  const WorkoutTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeNotifier.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Workout Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.currentTheme,
          home: const MainNavigationScreen(),
        );
      },
    );
  }
}
