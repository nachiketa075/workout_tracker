import 'package:flutter/material.dart';
import 'core/persistence/persistence_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_notifier.dart';
import 'features/navigation/presentation/screens/main_navigation_screen.dart';

/// Root widget for the Workout Tracker application.
///
/// Listens to [ThemeNotifier] to rebuild the entire widget tree when the
/// Black & White theme toggle changes, applying the new palette globally,
/// and reports storage problems (and one-time startup notices) to the user.
class WorkoutTrackerApp extends StatefulWidget {
  const WorkoutTrackerApp({super.key});

  @override
  State<WorkoutTrackerApp> createState() => _WorkoutTrackerAppState();
}

class _WorkoutTrackerAppState extends State<WorkoutTrackerApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _persistence = PersistenceService.instance;

  @override
  void initState() {
    super.initState();
    _persistence.saveError.addListener(_onSaveError);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notice = _persistence.takeStartupNotice();
      if (notice != null) _show(notice, seconds: 6);
    });
  }

  @override
  void dispose() {
    _persistence.saveError.removeListener(_onSaveError);
    super.dispose();
  }

  void _onSaveError() {
    final error = _persistence.saveError.value;
    if (error == null) return;
    _show('Changes not saved: $error It will retry automatically.', seconds: 5);
  }

  void _show(String message, {required int seconds}) {
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: Duration(seconds: seconds)),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeNotifier.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Workout Tracker',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messengerKey,
          theme: AppTheme.currentTheme,
          home: const MainNavigationScreen(),
        );
      },
    );
  }
}
